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
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_room_details.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_room_main_content.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audio_output_control.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_bluetooth_permission_notice.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_leave_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_invite_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/solo_room_keepalive.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';

class LiveRoomScreen extends ConsumerStatefulWidget {
  const LiveRoomScreen(this.id, {super.key});
  final String id;

  @override
  ConsumerState<LiveRoomScreen> createState() => _LiveRoomScreenState();
}

enum _RoomMenuAction { leave }

class _LiveRoomScreenState extends ConsumerState<LiveRoomScreen> {
  String get id => widget.id;

  bool _joinAttemptScheduled = false;
  LiveRoomFocus _focus = LiveRoomFocus.conversation;
  RoomMessage? _replyTo;
  final FocusNode _commentFocusNode = FocusNode();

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

  Future<void> leave(
    BuildContext context,
    LiveVoice session,
    String myId,
  ) async {
    final room = session.joined;
    String? successor;
    if (room?.role == 'HOST') {
      final guests = {
        for (final p in [...room!.speakers, ...room.audience])
          if (p.id != myId) p.id: p,
      };
      if (guests.isEmpty && room.room.count > 1) {
        await session.refresh();
        return;
      }
      final result = await showRoomSessionSheet<String>(
        context: context,
        voice: session,
        builder: (sheetContext) => RoomHostLeaveSheet(
          successors: guests.values.toList(),
          onSelect: (userId) => Navigator.pop(sheetContext, userId),
        ),
      );
      if (result == null) return;
      successor = result.isEmpty ? null : result;
    }
    await session.leave(successor: successor);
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
    await leave(context, session, myId);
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
    String myId,
  ) => StageActions(
    room: joined,
    currentUserId: myId,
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
    mediaControls: [
      if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
        RoomReactions(voice, showBursts: false),
        if (voice.canSwitchAudioOutput)
          RoomAudioOutputControl(
            available: voice.canSwitchAudioOutput,
            speakerPreferred: voice.speakerOutputPreferred,
            busy: voice.audioOutputBusy,
            onPressed: () => _toggleAudioOutput(context, voice),
          ),
      ],
    ],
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
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: context.l.minimize,
              icon: const Icon(Icons.keyboard_arrow_down),
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/rooms'),
            ),
            title: Semantics(
              liveRegion: connectionStatus != null,
              label: connectionStatus ?? room.title,
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (connectionLabel != null)
                      Text(
                        connectionLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelSmall?.copyWith(
                          color: voice.reconnecting
                              ? context.colors.secondary
                              : context.colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              if (isHere && joined != null)
                IconButton(
                  tooltip: context.l.inviteSomeone,
                  onPressed: voice.busy || !voice.connected || !voice.fresh
                      ? null
                      : () => showRoomSessionSheet<void>(
                          context: context,
                          voice: voice,
                          isScrollControlled: true,
                          builder: (context) => RoomInviteSheet(
                            myId: myId,
                            onInvite: (memberId) async {
                              final invited = await voice.perform((
                                roomId,
                              ) async {
                                await voice.api.inviteToRoom(roomId, memberId);
                              });
                              if (!invited) {
                                throw voice.error ??
                                    StateError('Room invitation failed');
                              }
                            },
                          ),
                        ),
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                ),
              if (isHere && joined?.role == 'HOST')
                IconButton(
                  tooltip: context.l.roomSettings,
                  onPressed: voice.busy || !voice.connected || !voice.fresh
                      ? null
                      : () => showHostSettings(context, ref, voice, joined!),
                  icon: const Icon(Icons.tune),
                ),
              if (isHere && joined != null)
                PopupMenuButton<_RoomMenuAction>(
                  tooltip: context.l.moreActions,
                  enabled: !voice.busy,
                  onSelected: (action) {
                    if (action == _RoomMenuAction.leave) {
                      unawaited(leave(context, voice, myId));
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _RoomMenuAction.leave,
                      child: Text(context.l.leave),
                    ),
                  ],
                ),
            ],
            bottom: isHere && voice.connected && joined != null
                ? _RoomFocusSelector(
                    selected: _focus,
                    height: (MediaQuery.textScalerOf(context).scale(16) + 40)
                        .clamp(64.0, 128.0)
                        .toDouble(),
                    onSelected: _selectFocus,
                  )
                : null,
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
                      RoomContextHeader(room: room),
                      const SizedBox(height: Space.lg),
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
                        const SizedBox(height: 16),
                        if (voice.busy)
                          FilledButton.icon(
                            onPressed: null,
                            icon: const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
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
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          Space.lg,
                          Space.sm,
                          Space.lg,
                          Space.sm,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (MediaQuery.viewInsetsOf(context).bottom == 0)
                              RoomReactionBursts(voice),
                            RoomCommentComposer(
                              key: ValueKey('room-composer-${joined.room.id}'),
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
                              replyTo: replyTo,
                              onClearReply: () {
                                voice.draftReplyTo = null;
                                setState(() => _replyTo = null);
                              },
                            ),
                            const SizedBox(height: Space.xs),
                            _buildStageActions(context, voice, joined, myId),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : null,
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
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.sm),
                  child: RoomContextHeader(room: room.room),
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

class _RoomFocusSelector extends StatelessWidget
    implements PreferredSizeWidget {
  const _RoomFocusSelector({
    required this.selected,
    required this.onSelected,
    required this.height,
  });

  final LiveRoomFocus selected;
  final ValueChanged<LiveRoomFocus> onSelected;
  final double height;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.lg,
        Space.xs,
        Space.lg,
        Space.sm,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scrollable =
                constraints.maxWidth < 360 ||
                MediaQuery.textScalerOf(context).scale(16) > 20;
            final segments = SegmentedButton<LiveRoomFocus>(
              showSelectedIcon: false,
              expandedInsets: scrollable ? null : EdgeInsets.zero,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return context.colors.primaryContainer;
                  }
                  return null;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return context.colors.onPrimaryContainer;
                  }
                  return null;
                }),
              ),
              segments: [
                ButtonSegment(
                  value: LiveRoomFocus.conversation,
                  label: Text(context.l.roomFocusConversation),
                ),
                ButtonSegment(
                  value: LiveRoomFocus.activity,
                  label: Text(context.l.roomFocusActivity),
                ),
                ButtonSegment(
                  value: LiveRoomFocus.comments,
                  label: Text(context.l.roomFocusComments),
                ),
              ],
              selected: {selected},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) onSelected(selection.first);
              },
            );
            if (!scrollable) return segments;
            return SingleChildScrollView(
              key: const ValueKey('room-focus-scroll'),
              scrollDirection: Axis.horizontal,
              child: segments,
            );
          },
        ),
      ),
    ),
  );
}
