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
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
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
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_standings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/leave_live_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_invite_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/solo_room_keepalive.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';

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
  bool _reactionsOpen = false;

  void _closeReactions() {
    if (_reactionsOpen) setState(() => _reactionsOpen = false);
  }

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
      _reactionsOpen = false;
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

  Future<void> _leaveAndReturn(
    BuildContext context,
    LiveVoice voice,
    String myId,
  ) async {
    final leavingId = id;
    if (!await leaveLiveRoom(context, voice, myId) ||
        !context.mounted ||
        id != leavingId ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/rooms');
    }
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
    if (voice.roomId != id ||
        voice.joined?.role != 'HOST' ||
        !voice.connected ||
        !voice.fresh ||
        voice.busy) {
      return;
    }
    await showRoomSessionSheet<void>(
      context: context,
      voice: voice,
      isScrollControlled: true,
      builder: (context) => RoomHostSettingsSheet(
        title: joined.room.title,
        topic: joined.room.topic,
        maxStageSeats: joined.maxStageSeats,
        onSave: (title, topic, seats) async {
          await voice.updateRoomSettings(
            title: title,
            topic: topic,
            maxStageSeats: seats,
          );
          ref.invalidate(roomDetailsProvider(id));
        },
      ),
    );
  }

  Future<void> _confirmEndRoom(BuildContext context, LiveVoice voice) async {
    final roomId = id;
    final confirmed = await confirmAction(
      context,
      context.l.endRoomConfirmationTitle,
      description: context.l.endRoomConfirmationMessage,
      action: context.l.endRoom,
      isDestructive: true,
      icon: Icons.power_settings_new,
    );
    if (!confirmed ||
        !context.mounted ||
        id != roomId ||
        voice.roomId != roomId ||
        voice.joined?.role != 'HOST' ||
        !voice.connected ||
        !voice.fresh ||
        voice.busy) {
      return;
    }
    try {
      await voice.closeRoom();
      if (mounted) ref.invalidate(roomDetailsProvider(roomId));
    } catch (_) {
      if (context.mounted && voice.roomId == roomId) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l.roomCloseFailed)));
      }
    }
  }

  Future<void> _sendRoomReaction(
    LiveVoice voice,
    String roomId,
    String reaction,
  ) async {
    _closeReactions();
    if (id == roomId &&
        voice.roomId == roomId &&
        voice.connected &&
        voice.fresh &&
        !voice.busy) {
      await voice.sendReaction(reaction);
    }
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
    inlineWhileCompact: keyboardOpen,
    keyboardAction: keyboardOpen ? const RoomHideKeyboardButton() : null,
    foldKeyboardIntoMore: true,
    compactActivityAction: _activityAction(context, voice, joined),
    composer: composer,
    canAct: voice.connected && voice.fresh && !voice.busy,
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
    onLeaveStage: () {
      final current = voice.joined;
      if (current?.room.id != joined.room.id ||
          current?.role != 'SPEAKER' ||
          voice.roomId != joined.room.id) {
        return;
      }
      voice.perform(voice.api.leaveStage);
    },
    onExtendMicroMic: () => _extendMicroMic(context, voice, myId),
    onJoinMicroMic: () =>
        voice.perform((roomId) => voice.api.joinMicroMic(roomId)),
    onToggleMicroMic: (enabled) =>
        voice.perform((roomId) => voice.api.microMic(roomId, enabled)),
    onLeaveRoom: null,
    reactionAction: RoomReactionShortcut(
      selected: _reactionsOpen && voice.connected && voice.fresh && !voice.busy,
      onPressed: voice.connected && voice.fresh && !voice.busy
          ? () => setState(() => _reactionsOpen = !_reactionsOpen)
          : null,
    ),
    activityAction: _activityButton(context, voice, joined),
    presentMoreSheet: (context, builder) => showRoomSessionSheet<VoidCallback>(
      context: context,
      voice: voice,
      showDragHandle: true,
      isScrollControlled: true,
      builder: builder,
    ),
    secondaryActions: [
      if (voice.microMicInvite case final invite?
          when joined.role == 'LISTENER') ...[
        (
          label: context.l.microMicAcceptAction,
          icon: Icons.mic_external_on,
          onPressed: voice.connected && voice.fresh && !voice.busy
              ? () => voice.respondToMicroMicInvite(
                  true,
                  expectedInviteId: invite.id,
                )
              : null,
        ),
        (
          label: context.l.microMicPassAction,
          icon: Icons.close,
          onPressed: voice.connected && voice.fresh && !voice.busy
              ? () => voice.respondToMicroMicInvite(
                  false,
                  expectedInviteId: invite.id,
                )
              : null,
        ),
      ],
      (
        label: context.l.roomSeeAllSpeakers,
        icon: Icons.groups_outlined,
        onPressed: () => showRoomStageRoster(
          context: context,
          voice: voice,
          room: joined,
          currentUserId: myId,
          imageOrigin: Uri.parse(ref.read(configurationProvider).userOrigin),
        ),
      ),
      if (joined.audienceCount > 0)
        (
          label: context.l.viewAllListeners,
          icon: Icons.headphones_outlined,
          onPressed: () => showRoomAudienceRoster(
            context: context,
            voice: voice,
            room: joined,
            currentUserId: myId,
            imageOrigin: Uri.parse(ref.read(configurationProvider).userOrigin),
          ),
        ),
      if (keyboardOpen && MediaQuery.sizeOf(context).width < 484)
        (
          label: context.l.roomHideKeyboard,
          icon: Icons.keyboard_hide_outlined,
          onPressed: dismissRoomKeyboard,
        ),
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
      if (keyboardOpen || MediaQuery.sizeOf(context).width < 400)
        (
          label: context.l.inviteSomeone,
          icon: Icons.group_add_outlined,
          onPressed: voice.connected && voice.fresh && !voice.busy
              ? () => _inviteSomeone(context, voice, myId)
              : null,
        ),
      if (keyboardOpen && !roomHeaderFitsWithKeyboard(context))
        (
          label: context.l.roomLeave,
          icon: Icons.logout_rounded,
          onPressed: voice.busy
              ? null
              : () => unawaited(_leaveAndReturn(context, voice, myId)),
        ),
      if (!joined.standings.isEmpty &&
          (keyboardOpen || !roomHeaderShowsStandings(context)))
        (
          label: context.l.roomStandings,
          icon: Icons.leaderboard_outlined,
          onPressed: () => showRoomStandings(context, voice, myId),
        ),
      if (keyboardOpen &&
          !roomHeaderFitsWithKeyboard(context) &&
          joined.role == 'HOST')
        (
          label: context.l.roomSettings,
          icon: Icons.tune,
          onPressed: voice.connected && voice.fresh && !voice.busy
              ? () => showHostSettings(context, ref, voice, joined)
              : null,
        ),
    ],
  );

  RoomToolbarAction? _activityAction(
    BuildContext context,
    LiveVoice voice,
    JoinedRoom room,
  ) {
    final active = room.activity;
    final hasActive = active != null || room.poll != null;
    if (!hasActive && availableRoomActivities(room).isEmpty) return null;
    final selected = _focus == LiveRoomFocus.activity;
    return (
      label: selected
          ? context.l.roomFocusConversation
          : active == null
          ? (hasActive ? context.l.poll : context.l.startActivity)
          : RoomActivity.values
                    .where((activity) => activity.code == active['type'])
                    .firstOrNull
                    ?.label(context) ??
                context.l.roomFocusActivity,
      icon: selected
          ? Icons.close_fullscreen
          : active == null
          ? (hasActive ? activityIcon('POLL') : Icons.sports_esports_outlined)
          : activityIcon(active['type'] as String? ?? ''),
      onPressed: hasActive
          ? () => _selectFocus(
              selected ? LiveRoomFocus.conversation : LiveRoomFocus.activity,
            )
          : !voice.connected || !voice.fresh || voice.busy
          ? null
          : () => showRoomActivityPicker(context, voice, room),
    );
  }

  Widget? _activityButton(
    BuildContext context,
    LiveVoice voice,
    JoinedRoom room,
  ) {
    final action = _activityAction(context, voice, room);
    if (action == null) return null;
    return IconButton(
      key: const ValueKey('room-play'),
      tooltip: action.label,
      icon: Icon(action.icon),
      style: room.activity == null
          ? null
          : IconButton.styleFrom(
              backgroundColor: context.colors.tertiaryContainer,
              foregroundColor: context.colors.onTertiaryContainer,
              shape: SadaShapes.large,
            ),
      onPressed: action.onPressed,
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
                  canManageRoom: voice.connected && voice.fresh && !voice.busy,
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
            (voice.roomId == id &&
                !voice.connected &&
                !voice.reconnecting &&
                !voice.busy)) {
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
                  action: FilledButton(
                    onPressed: () => context.go('/rooms'),
                    child: Text(context.l.rooms),
                  ),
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
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final keyboardOpen = keyboardInset > 0;
        final tightKeyboard = !roomHeaderFitsWithKeyboard(context);
        final reactionsVisible =
            isHere &&
            voice.connected &&
            voice.fresh &&
            !voice.busy &&
            _reactionsOpen;
        final dock = joined != null
            ? Material(
                color: context.colors.surfaceContainerLow,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: SadaBreakpoints.contentMaxWidth + 2 * Space.lg,
                    ),
                    child: Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        Space.sm,
                        Space.xs,
                        Space.sm,
                        Space.xs,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (reactionsVisible)
                            Padding(
                              padding: const EdgeInsets.only(bottom: Space.xs),
                              child: RoomReactionStrip(
                                onReaction: (reaction) => unawaited(
                                  _sendRoomReaction(
                                    voice,
                                    joined.room.id,
                                    reaction.$1,
                                  ),
                                ),
                              ),
                            ),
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
                                nativeLanguage: profile.value!.nativeLanguage,
                                participants: [
                                  ...joined.speakers,
                                  ...joined.audience,
                                ],
                                imageOrigin: imageOrigin,
                                gifApiKey: configuration.klipyApiKey,
                                focusNode: _commentFocusNode,
                                keyboardOpen: keyboardOpen,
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
              )
            : null;
        return PopScope<Object?>(
          canPop:
              !reactionsVisible &&
              !keyboardOpen &&
              _focus == LiveRoomFocus.conversation,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (reactionsVisible) {
              _closeReactions();
            } else if (keyboardOpen) {
              dismissRoomKeyboard();
            } else if (_focus != LiveRoomFocus.conversation) {
              _selectFocus(LiveRoomFocus.conversation);
            }
          },
          child: Scaffold(
            appBar: tightKeyboard
                ? null
                : roomHeaderBar(
                    context,
                    onMinimize: () =>
                        context.canPop() ? context.pop() : context.go('/rooms'),
                    title: RoomHeaderTitle(
                      title: room.title,
                      language: room.language,
                      count: joined != null && isHere
                          ? joined.speakers.length + joined.audienceCount
                          : room.count,
                      connectionAnnouncement: connectionStatus,
                      connected: isHere && voice.connected,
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
                      if (isHere &&
                          voice.connected &&
                          !keyboardOpen &&
                          MediaQuery.sizeOf(context).width >= 400)
                        RoomHeaderButton(
                          key: const ValueKey('room-header-invite'),
                          kind: RoomHeaderAction.invite,
                          onPressed:
                              voice.connected && voice.fresh && !voice.busy
                              ? () => _inviteSomeone(context, voice, myId)
                              : null,
                        ),
                      if (isHere &&
                          joined != null &&
                          !joined.standings.isEmpty &&
                          !keyboardOpen &&
                          roomHeaderShowsStandings(context))
                        RoomHeaderButton(
                          key: const ValueKey('room-header-standings'),
                          kind: RoomHeaderAction.standings,
                          onPressed: () =>
                              showRoomStandings(context, voice, myId),
                        ),
                      if (isHere && joined?.role == 'HOST')
                        RoomHostMenu(
                          key: const ValueKey('room-header-host-menu'),
                          enabled: !voice.busy,
                          onSettings: voice.connected && voice.fresh
                              ? () => showHostSettings(
                                  context,
                                  ref,
                                  voice,
                                  joined!,
                                )
                              : null,
                          onLeave: () =>
                              unawaited(_leaveAndReturn(context, voice, myId)),
                          onEnd: voice.connected && voice.fresh
                              ? () => unawaited(_confirmEndRoom(context, voice))
                              : null,
                        )
                      else if (isHere && joined != null)
                        RoomHeaderButton(
                          key: const ValueKey('room-toolbar-leave'),
                          kind: RoomHeaderAction.leave,
                          onPressed: voice.busy
                              ? null
                              : () => unawaited(
                                  _leaveAndReturn(context, voice, myId),
                                ),
                        ),
                    ],
                  ),
            body: SafeArea(
              top: tightKeyboard,
              child: joined != null
                  ? Column(
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _activeRoomBody(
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
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (mounted) {
                                      _commentFocusNode.requestFocus();
                                    }
                                  });
                                },
                              ),
                              if (!keyboardOpen &&
                                  voice.reactionBursts.isNotEmpty)
                                PositionedDirectional(
                                  end: Space.md,
                                  bottom: Space.sm,
                                  child: RoomReactionBursts(
                                    voice,
                                    key: const ValueKey(
                                      'room-reaction-overlay',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (dock != null)
                          TapRegion(
                            onTapOutside: (_) => _closeReactions(),
                            child: dock,
                          ),
                      ],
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
    final body = LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = roomUsesSplitLayout(context)
            ? ((constraints.maxWidth - 1280) / 2).clamp(
                Space.lg,
                double.infinity,
              )
            : SadaLayout.pageInset(constraints.maxWidth);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * (keyboardOpen ? .40 : .46),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (room.role == 'LISTENER')
                        MicroMicInvitePrompt(voice: voice),
                      if (!keyboardOpen)
                        if (distinctRoomTopic(room.room.topic)
                            case final topic?)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: Space.sm,
                            ),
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
                      if (!voice.connected)
                        Row(
                          key: const ValueKey('room-recovery-status'),
                          children: [
                            Icon(
                              Icons.sync,
                              size: 18,
                              color: context.colors.primary,
                            ),
                            const SizedBox(width: Space.sm),
                            Expanded(
                              child: Text(
                                voice.reconnecting || voice.busy
                                    ? context.l.reconnecting
                                    : context.l.reconnect,
                                style: context.text.labelLarge,
                              ),
                            ),
                            if (!voice.reconnecting && !voice.busy)
                              TextButton(
                                onPressed: () => voice.connect(room.room.id),
                                child: Text(context.l.tryAgain),
                              ),
                          ],
                        ),
                      if (voice.error != null &&
                          (!keyboardOpen || voice.connected))
                        Semantics(
                          liveRegion: true,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: Space.xs),
                            child: Text(switch (voice.error) {
                              MicrophoneFailure.permissionDenied =>
                                context.l.micPermissionHelp,
                              MicrophoneFailure.unavailable =>
                                context.l.micUnavailable,
                              _ => requestMessage(context, voice.error!),
                            }),
                          ),
                        ),
                      if (voice.busy && voice.connected)
                        const LinearProgressIndicator(),
                      if (room.role == 'HOST')
                        SoloRoomKeepalive(voice: voice, room: room, myId: myId),
                      if (voice.connected && !voice.fresh)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: voice.refresh,
                            child: Text(context.l.tryAgain),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: LiveRoomMainContent(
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
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    return RoomKeyboardOutsideTap(
      enabled: keyboardOpen,
      editorFocus: _commentFocusNode,
      child: body,
    );
  }
}
