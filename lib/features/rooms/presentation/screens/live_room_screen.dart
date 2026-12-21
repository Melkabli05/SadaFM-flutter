import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_room_details.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_room_main_content.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_bluetooth_permission_notice.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_standings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/leave_live_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_invite_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/solo_room_keepalive.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';

class LiveRoomScreen extends ConsumerStatefulWidget {
  const LiveRoomScreen(this.id, {super.key});
  final String id;

  @override
  ConsumerState<LiveRoomScreen> createState() => _LiveRoomScreenState();
}

class _LiveRoomScreenState extends ConsumerState<LiveRoomScreen> {
  String get id => widget.id;

  bool _joinAttemptScheduled = false;
  LiveRoomFocus _focus = LiveRoomFocus.conversation;
  RoomMessage? _replyTo;
  final FocusNode _commentFocusNode = FocusNode();
  final GlobalKey _commentComposerKey = GlobalKey();

  @override
  void dispose() {
    _commentFocusNode.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LiveRoomScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _joinAttemptScheduled = false;
      _focus = LiveRoomFocus.conversation;
      _replyTo = null;
    }
  }

  String? _connectionStatus(
    BuildContext context,
    LiveVoice voice,
    String roomTitle,
  ) {
    if (voice.roomId != id) return null;
    if (voice.reconnecting) return context.l.roomReconnectingStatus(roomTitle);
    if (voice.connected) return context.l.roomConnectedStatus(roomTitle);
    if (voice.busy) return context.l.roomJoiningStatus(roomTitle);
    if (voice.error != null) return null;
    return context.l.roomDisconnectedStatus(roomTitle);
  }

  String? _connectionLabel(BuildContext context, LiveVoice voice) {
    if (voice.roomId != id) return null;
    if (voice.reconnecting) return context.l.reconnecting;
    if (voice.connected) return context.l.connected;
    if (voice.busy) return context.l.joining;
    if (voice.error != null) return null;
    return context.l.reconnect;
  }

  Future<void> switchRoom(
    BuildContext context,
    LiveVoice session,
    String myId,
  ) async {
    final confirmed = await confirmAction(
      context,
      context.l.switchConfirm,
      description: context.l.liveSwitchDetails,
      action: context.l.switchLiveRoom,
    );
    if (!confirmed || !context.mounted) return;
    await leaveLiveRoom(context, session, myId);
    if (!context.mounted || session.roomId != null) return;
    await session.connect(id);
  }

  Future<void> showHostSettings(
    BuildContext context,
    WidgetRef ref,
    LiveVoice voice,
    JoinedRoom joined,
  ) async {
    await showRoomSessionSheet<void>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      builder: (context) => RoomHostSettingsSheet(
        room: joined,
        onSave: (title, topic, seats) async {
          await voice.updateRoomSettings(
            title: title,
            topic: topic,
            maxStageSeats: seats,
          );
          ref.invalidate(roomDetailsProvider(id));
        },
        onClose: () async {
          await voice.closeRoom();
          ref.invalidate(roomDetailsProvider(id));
        },
      ),
    );
  }

  Widget _buildStageActions(
    BuildContext context,
    LiveVoice voice,
    JoinedRoom joined,
    String myId, {
    required bool keyboardOpen,
    required Widget composer,
  }) => StageActions(
    room: joined,
    currentUserId: myId,
    compact: keyboardOpen,
    composer: composer,
    canAct: voice.fresh && !voice.busy,
    microphoneOn: voice.micOn,
    canPublish: voice.mayPublish,
    isMicroMicSeat: voice.isMicroMicSeat(myId),
    microMicSecondsRemaining: voice.microMicSecondsRemaining(myId),
    onJoinStage: () => voice.perform(voice.api.joinStage),
    onToggleRaisedHand: () => voice.perform(
      (roomId) => voice.api.raiseHand(roomId, !joined.raised(myId)),
    ),
    onAcceptInvite: () =>
        voice.perform((roomId) => voice.api.acceptInvite(roomId)),
    onToggleMicrophone: () => voice.microphone(!voice.micOn),
    onDeclineInvite: () =>
        voice.perform((roomId) => voice.api.declineInvite(roomId)),
    onLeaveStage: () => voice.perform((roomId) => voice.api.leaveStage(roomId)),
    onExtendMicroMic: () => _extendMicroMic(context, voice, myId),
    onJoinMicroMic: () =>
        voice.perform((roomId) => voice.api.joinMicroMic(roomId)),
    onToggleMicroMic: (enabled) =>
        voice.perform((roomId) => voice.api.microMic(roomId, enabled)),
    onLeaveRoom: null,
    reactionAction: RoomReactions(voice, showBursts: false, tonal: false),
    activityAction: _activityButton(context, voice, joined),
    presentMoreSheet: (context, builder) => showRoomSessionSheet<VoidCallback>(
      context: context,
      voice: voice,
      showDragHandle: true,
      isScrollControlled: true,
      builder: builder,
    ),
    secondaryActions: [
      if (joined.canManage && joined.queue.isNotEmpty)
        (
          label: context.l.raisedHands,
          icon: Icons.back_hand_outlined,
          onPressed: () => _showRaisedHands(context, voice),
        ),
      if (voice.canSwitchAudioOutput)
        (
          label: voice.speakerOutputPreferred
              ? context.l.usePhoneEarpiece
              : context.l.useSpeaker,
          icon: voice.speakerOutputPreferred ? Icons.hearing : Icons.volume_up,
          onPressed: voice.audioOutputBusy
              ? null
              : () => _toggleAudioOutput(context, voice),
        ),
      if (keyboardOpen)
        (
          label: context.l.inviteSomeone,
          icon: Icons.person_add_alt_1_outlined,
          onPressed: voice.fresh && !voice.busy
              ? () => _inviteSomeone(context, voice, myId)
              : null,
        ),
      if (joined.role == 'HOST')
        (
          label: context.l.roomSettings,
          icon: Icons.tune,
          onPressed: voice.fresh && !voice.busy
              ? () => showHostSettings(context, ref, voice, joined)
              : null,
        ),
    ],
  );

  Widget _activityButton(
    BuildContext context,
    LiveVoice voice,
    JoinedRoom room,
  ) {
    final active = room.activity;
    final selected = _focus == LiveRoomFocus.activity;
    return IconButton(
      key: const ValueKey('room-play'),
      tooltip: selected
          ? context.l.roomFocusConversation
          : active == null
          ? context.l.startActivity
          : RoomActivity.values
                    .where((activity) => activity.code == active['type'])
                    .firstOrNull
                    ?.label(context) ??
                context.l.roomFocusActivity,
      isSelected: selected,
      selectedIcon: const Icon(Icons.close_fullscreen),
      icon: const Icon(Icons.sports_esports_outlined),
      style: active == null
          ? null
          : IconButton.styleFrom(
              backgroundColor: context.colors.tertiaryContainer,
              foregroundColor: context.colors.onTertiaryContainer,
              shape: SadaShapes.large,
            ),
      onPressed: active != null
          ? () => _selectFocus(
              selected ? LiveRoomFocus.conversation : LiveRoomFocus.activity,
            )
          : (!voice.fresh ||
                voice.busy ||
                availableRoomActivities(room).isEmpty)
          ? null
          : () => showRoomActivityPicker(context, voice, room),
    );
  }

  Future<void> _inviteSomeone(
    BuildContext context,
    LiveVoice voice,
    String myId,
  ) => showRoomSessionSheet<void>(
    context: context,
    voice: voice,
    isScrollControlled: true,
    builder: (_) => RoomInviteSheet(
      myId: myId,
      onInvite: (memberId) async {
        final invited = await voice.perform(
          (roomId) => voice.api.inviteToRoom(roomId, memberId),
        );
        if (!invited) throw voice.error ?? StateError('Room invitation failed');
      },
    ),
  );

  Future<void> _showRaisedHands(BuildContext context, LiveVoice voice) =>
      showRoomSessionSheet<void>(
        context: context,
        voice: voice,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: ListenableBuilder(
              listenable: voice,
              builder: (context, _) {
                final room = voice.joined;
                if (room == null || !room.canManage) {
                  return const SizedBox.shrink();
                }
                return RoomRaisedHands(
                  voice: voice,
                  room: room,
                  members: room.queue,
                  canManageRoom: voice.fresh && !voice.busy,
                  imageOrigin: Uri.parse(
                    ref.read(configurationProvider).userOrigin,
                  ),
                );
              },
            ),
          ),
        ),
      );

  Future<void> _extendMicroMic(
    BuildContext context,
    LiveVoice voice,
    String userId,
  ) async {
    final extended = await voice.extendMicroMic(userId);
    if (extended && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l.microMicExtended)));
    }
  }

  Future<void> _toggleAudioOutput(BuildContext context, LiveVoice voice) async {
    final changed = await voice.setSpeakerOutputPreferred(
      !voice.speakerOutputPreferred,
    );
    if (!changed && voice.audioOutputError != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l.audioOutputFailed)));
    }
  }

  Future<void> _openAppSettings(BuildContext context) async {
    final opened = await openAppSettings();
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l.appSettingsUnavailable)));
    }
  }

  bool _hasBluetoothPermissionNotice(LiveVoice voice) =>
      switch (voice.bluetoothPermissionState) {
        RoomBluetoothPermissionState.denied ||
        RoomBluetoothPermissionState.permanentlyDenied ||
        RoomBluetoothPermissionState.failed => true,
        _ => false,
      };

  void _selectFocus(LiveRoomFocus focus) {
    if (focus == LiveRoomFocus.activity && _commentFocusNode.hasFocus) {
      _commentFocusNode.unfocus();
    }
    setState(() => _focus = focus);
  }

  @override
  Widget build(BuildContext context) {
    final voice = ref.watch(liveVoiceProvider);
    final profile = ref.watch(memberProfileProvider);
    final myId = profile.value?.id;
    if (myId == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: profile.hasError
              ? RequestFeedback(
                  profile.error!,
                  () => ref.invalidate(memberProfileProvider),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final configuration = ref.watch(configurationProvider);
    final imageOrigin = Uri.parse(configuration.userOrigin);
    final details = ref.watch(roomDetailsProvider(id));
    if (!_joinAttemptScheduled && details.asData?.value != null) {
      _joinAttemptScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || voice.unavailableRoom?.roomId == id) return;
        if (voice.roomId == null ||
            (voice.roomId == id && !voice.connected && !voice.busy)) {
          unawaited(voice.connect(id));
        }
      });
    }
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final unavailable = voice.unavailableRoom;
        if (unavailable?.roomId == id) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Semantics(
                liveRegion: true,
                child: EmptyContent(
                  icon: Icons.headset_off_outlined,
                  text: unavailable!.ended
                      ? context.l.roomEnded
                      : context.l.roomUnavailable,
                ),
              ),
            ),
          );
        }
        final isHere = voice.roomId == id;
        final joined = isHere ? voice.joined : null;
        final replyTo = _replyTo ?? (isHere ? voice.draftReplyTo : null);
        final room = joined?.room ?? details.asData?.value;
        if (room == null) {
          final failure = details.error;
          final ended =
              failure is ApiFailure &&
              failure.status == 404 &&
              failure.problemType ==
                  'urn:SadaFM:live-communication:problem:voice-room-not-found';
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: ended
                  ? EmptyContent(
                      icon: Icons.headset_off_outlined,
                      text: context.l.roomEnded,
                    )
                  : details.hasError
                  ? RequestFeedback(
                      details.error!,
                      () => ref.invalidate(roomDetailsProvider(id)),
                    )
                  : const CircularProgressIndicator(),
            ),
          );
        }
        final connectionStatus = _connectionStatus(context, voice, room.title);
        final connectionLabel = _connectionLabel(context, voice);
        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        return PopScope<Object?>(
          canPop: !keyboardOpen && _focus == LiveRoomFocus.conversation,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (keyboardOpen) {
              FocusManager.instance.primaryFocus?.unfocus();
            } else if (_focus != LiveRoomFocus.conversation) {
              _selectFocus(LiveRoomFocus.conversation);
            }
          },
          child: Scaffold(
            appBar: AppBar(
              toolbarHeight: RoomHeaderTitle.toolbarHeight(context),
              titleSpacing: Space.xs,
              leading: IconButton(
                tooltip: context.l.minimize,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/rooms'),
              ),
              title: RoomHeaderTitle(
                title: room.title,
                language: room.language,
                count: joined != null && isHere
                    ? joined.speakers.length + joined.audienceCount
                    : room.count,
                connectionAnnouncement: connectionStatus,
                status: connectionLabel != null && !voice.connected
                    ? SadaStatusCue(
                        icon: Icons.sync,
                        label: connectionLabel,
                        maxLines: 1,
                        color: context.colors.onSurfaceVariant,
                      )
                    : null,
              ),
              actions: [
                if (isHere && voice.connected && !keyboardOpen)
                  IconButton.filledTonal(
                    key: const ValueKey('room-header-invite'),
                    tooltip: context.l.inviteSomeone,
                    style: IconButton.styleFrom(
                      backgroundColor: context.colors.secondaryContainer,
                      foregroundColor: context.colors.onSecondaryContainer,
                      minimumSize: const Size.square(Space.xxxxl),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    onPressed: voice.fresh && !voice.busy
                        ? () => _inviteSomeone(context, voice, myId)
                        : null,
                  ),
                if (isHere &&
                    joined != null &&
                    !joined.standings.isEmpty &&
                    !keyboardOpen)
                  IconButton(
                    tooltip: context.l.roomStandings,
                    icon: const Icon(Icons.leaderboard_outlined),
                    onPressed: () => showRoomStandings(context, voice, myId),
                  ),
                if (isHere && joined != null)
                  IconButton.filledTonal(
                    key: const ValueKey('room-toolbar-leave'),
                    tooltip: context.l.leave,
                    style: IconButton.styleFrom(
                      backgroundColor: context.colors.surfaceContainerHigh,
                      foregroundColor: context.colors.onSurfaceVariant,
                      minimumSize: const Size.square(Space.xxxxl),
                    ),
                    icon: const Icon(Icons.call_end_outlined),
                    onPressed: voice.busy
                        ? null
                        : () => unawaited(leaveLiveRoom(context, voice, myId)),
                  ),
              ],
            ),
            body: SafeArea(
              top: false,
              child: isHere && voice.connected && joined != null
                  ? _activeRoomBody(
                      context,
                      voice: voice,
                      room: joined,
                      myId: myId,
                      nativeLanguage: profile.value!.nativeLanguage,
                      imageOrigin: imageOrigin,
                      gifApiKey: configuration.klipyApiKey,
                      replyTo: replyTo,
                      onReplySelected: (message) {
                        voice.draftReplyTo = message;
                        setState(() => _replyTo = message);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _commentFocusNode.requestFocus();
                        });
                      },
                    )
                  : PageBody(
                      children: [
                        if (distinctRoomTopic(room.topic)
                            case final topic?) ...[
                          RoomTopicCue(topic),
                          const SizedBox(height: Space.lg),
                        ],
                        if (_hasBluetoothPermissionNotice(voice)) ...[
                          RoomBluetoothPermissionNotice(
                            state: voice.bluetoothPermissionState,
                            busy: voice.bluetoothPermissionBusy,
                            onRetry: voice.retryBluetoothPermission,
                            onOpenSettings: () => _openAppSettings(context),
                          ),
                          const SizedBox(height: Space.md),
                        ],
                        if ((isHere || voice.roomId == null) &&
                            voice.error != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(switch (voice.error) {
                              MicrophoneFailure.permissionDenied =>
                                context.l.micPermissionHelp,
                              MicrophoneFailure.unavailable =>
                                context.l.micUnavailable,
                              _ => requestMessage(context, voice.error!),
                            }),
                          ),
                        if (voice.busy) const LinearProgressIndicator(),
                        if (isHere && joined != null)
                          SoloRoomKeepalive(
                            voice: voice,
                            room: joined,
                            myId: myId,
                          ),
                        if (isHere && joined?.role == 'LISTENER')
                          MicroMicInvitePrompt(voice: voice),
                        if (!isHere || !voice.connected) ...[
                          const SizedBox(height: Space.lg),
                          if (voice.busy)
                            FilledButton.icon(
                              onPressed: null,
                              icon: const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              label: Text(context.l.joining),
                            )
                          else if (voice.roomId == null || isHere)
                            FilledButton.icon(
                              onPressed: voice.busy
                                  ? null
                                  : () => voice.connect(id),
                              icon: const Icon(Icons.headphones),
                              label: Text(
                                isHere
                                    ? context.l.reconnect
                                    : context.l.joinMuted,
                              ),
                            ),
                          if (voice.roomId != null && !isHere)
                            FilledButton.icon(
                              onPressed: voice.busy
                                  ? null
                                  : () => switchRoom(context, voice, myId),
                              icon: const Icon(Icons.swap_horiz),
                              label: Text(context.l.switchLiveRoom),
                            ),
                        ],
                        if (isHere && !voice.connected && voice.micOn)
                          FilledButton.icon(
                            onPressed: () => voice.microphone(false),
                            icon: const Icon(Icons.mic_off),
                            label: Text(context.l.mute),
                          ),
                        if (isHere && voice.connected && !voice.fresh)
                          TextButton(
                            onPressed: voice.refresh,
                            child: Text(context.l.tryAgain),
                          ),
                      ],
                    ),
            ),
            bottomNavigationBar: isHere && voice.connected && joined != null
                ? AnimatedPadding(
                    duration: SadaMotion.duration(context, SadaMotion.fast),
                    curve: SadaMotion.spatialCurve,
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: SafeArea(
                      top: false,
                      child: Material(
                        color: context.colors.surfaceContainerLow,
                        child: Center(
                          heightFactor: 1,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth:
                                  SadaBreakpoints.contentMaxWidth +
                                  2 * Space.lg,
                            ),
                            child: Padding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                Space.lg,
                                keyboardOpen ? Space.xs : Space.sm,
                                Space.lg,
                                keyboardOpen ? Space.xs : Space.sm,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!keyboardOpen) RoomReactionBursts(voice),
                                  _buildStageActions(
                                    context,
                                    voice,
                                    joined,
                                    myId,
                                    keyboardOpen: keyboardOpen,
                                    composer: KeyedSubtree(
                                      key: _commentComposerKey,
                                      child: RoomCommentComposer(
                                        key: ValueKey(
                                          'room-composer-${joined.room.id}',
                                        ),
                                        voice: voice,
                                        room: joined,
                                        myId: myId,
                                        nativeLanguage:
                                            profile.value!.nativeLanguage,
                                        participants: [
                                          ...joined.speakers,
                                          ...joined.audience,
                                        ],
                                        imageOrigin: imageOrigin,
                                        gifApiKey: configuration.klipyApiKey,
                                        focusNode: _commentFocusNode,
                                        replyTo: replyTo,
                                        onClearReply: () {
                                          voice.draftReplyTo = null;
                                          setState(() => _replyTo = null);
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _activeRoomBody(
    BuildContext context, {
    required LiveVoice voice,
    required JoinedRoom room,
    required String myId,
    required String nativeLanguage,
    required Uri imageOrigin,
    required String gifApiKey,
    required RoomMessage? replyTo,
    required ValueChanged<RoomMessage> onReplySelected,
  }) {
    // Read from the room shell; Scaffold may remove keyboard insets from its body.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding =
            constraints.maxWidth >
                SadaBreakpoints.contentMaxWidth + 2 * Space.page
            ? (constraints.maxWidth - SadaBreakpoints.contentMaxWidth) / 2
            : constraints.maxWidth < SadaBreakpoints.extraCompact
            ? Space.lg
            : Space.page;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!keyboardOpen)
                if (distinctRoomTopic(room.room.topic) case final topic?)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.sm),
                    child: RoomTopicCue(topic),
                  ),
              if (_hasBluetoothPermissionNotice(voice)) ...[
                RoomBluetoothPermissionNotice(
                  state: voice.bluetoothPermissionState,
                  busy: voice.bluetoothPermissionBusy,
                  onRetry: voice.retryBluetoothPermission,
                  onOpenSettings: () => _openAppSettings(context),
                ),
                const SizedBox(height: Space.xs),
              ],
              if (voice.error != null)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Text(switch (voice.error) {
                      MicrophoneFailure.permissionDenied =>
                        context.l.micPermissionHelp,
                      MicrophoneFailure.unavailable => context.l.micUnavailable,
                      _ => requestMessage(context, voice.error!),
                    }),
                  ),
                ),
              if (voice.busy) const LinearProgressIndicator(),
              if (room.role == 'HOST')
                SoloRoomKeepalive(voice: voice, room: room, myId: myId),
              if (room.role == 'LISTENER') MicroMicInvitePrompt(voice: voice),
              if (voice.connected && !voice.fresh)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: voice.refresh,
                    child: Text(context.l.tryAgain),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: ListenableBuilder(
                    listenable: _commentFocusNode,
                    builder: (context, _) {
                      return LiveRoomMainContent(
                        key: ValueKey(room.room.id),
                        voice: voice,
                        room: room,
                        currentUserId: myId,
                        nativeLanguage: nativeLanguage,
                        imageOrigin: imageOrigin,
                        focus: _focus,
                        onFocusChanged: _selectFocus,
                        onReplySelected: onReplySelected,
                        keyboardOpen: keyboardOpen,
                        commentTyping:
                            keyboardOpen && _commentFocusNode.hasFocus,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
