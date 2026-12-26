import 'dart:async';

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_input_mode.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_composer_context.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_room_details.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_room_main_content.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audio_routes_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_bluetooth_permission_notice.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_scaffold.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_adaptive_layout.dart';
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
  bool _reactionsOpen = false;

  void _closeReactions() {
    if (_reactionsOpen) setState(() => _reactionsOpen = false);
  }

  final FocusNode _commentFocusNode = FocusNode();
  final GlobalKey _commentComposerKey = GlobalKey();
  final _activityFocusNode = FocusNode(debugLabel: 'Room activity input');
  final _activityText = TextEditingController();
  ({
    String roomId,
    String activityId,
    String? prompt,
    String? turnUserId,
    int? turn,
  })?
  _activityInputKey;
  bool _sendingActivity = false;
  Object? _offeredStoryTurn;

  ActivityInputMode? _activeInput(JoinedRoom? room, String me) =>
      room != null &&
          _activityInputKey != null &&
          _activityInputKey == room.activityDraftKey
      ? ActivityInputMode.forRoom(room, me)
      : null;

  void _composeActivity(LiveVoice voice, String me, {bool focus = true}) {
    final room = voice.joined;
    if (room == null ||
        room.room.id != id ||
        !voice.connected ||
        !voice.fresh ||
        voice.busy ||
        ActivityInputMode.forRoom(room, me) == null ||
        room.activityDraftKey == null) {
      return;
    }
    final key = room.activityDraftKey!;
    if (ActivityInputMode.forRoom(room, me) == ActivityInputMode.story) {
      _offeredStoryTurn = key;
    }
    _commentFocusNode.unfocus();
    setState(() {
      _activityInputKey = key;
      _activityText.text = voice.activityDraftKey == key
          ? voice.activityDraft
          : '';
      _activityText.selection = TextSelection.collapsed(
        offset: _activityText.text.length,
      );
      _focus = LiveRoomFocus.conversation;
      _reactionsOpen = false;
    });
    if (focus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _activeInput(voice.joined, me) != null) {
          _activityFocusNode.requestFocus();
        }
      });
    }
  }

  void _closeActivityInput({bool focusChat = false}) {
    _activityFocusNode.unfocus();
    if (_activityInputKey != null) setState(() => _activityInputKey = null);
    if (focusChat) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _commentFocusNode.requestFocus();
      });
    }
  }

  Future<void> _sendActivity(LiveVoice voice, String me) async {
    final current = voice.joined;
    final mode = _activeInput(current, me);
    final key = _activityInputKey;
    final value = _activityText.text.trim();
    if (_sendingActivity ||
        current == null ||
        mode == null ||
        key == null ||
        !voice.connected ||
        !voice.fresh ||
        voice.busy ||
        value.isEmpty ||
        value.characters.length > mode.limit) {
      return;
    }
    setState(() => _sendingActivity = true);
    try {
      final actions = ref.read(liveActivityActionsProvider(voice));
      final turn = current.activity?['turn'];
      final ok = mode == ActivityInputMode.story
          ? await actions.storyLine(
              value,
              activityId: key.activityId,
              expectedTurn: turn is int ? turn : null,
            )
          : await actions.wordGuess(value, activityId: key.activityId);
      if (ok &&
          mounted &&
          _activityInputKey == key &&
          _activityText.text.trim() == value) {
        _activityText.clear();
        if (voice.activityDraftKey == key) voice.clearActivityDraft();
        if (_activeInput(voice.joined, me) == null) _closeActivityInput();
      }
    } finally {
      if (mounted) setState(() => _sendingActivity = false);
    }
  }

  Widget _gameComposer(
    BuildContext context,
    LiveVoice voice,
    JoinedRoom room,
    String me,
    ActivityInputMode mode,
    bool keyboard,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ActivityComposerContext(
        mode: mode,
        countdown: room.activity?['endsAt'] is int
            ? ActivityCountdown(
                endsAt: room.activity!['endsAt'] as int,
                startedAt: room.activity?['startedAt'] is int
                    ? room.activity!['startedAt'] as int
                    : null,
                now: () => voice.serverNowMillis,
              )
            : null,
        prompt: room.activity?['prompt'] as String?,
        wordMask: mode == ActivityInputMode.word
            ? (room.activity?['wordMask'] as String?)
            : null,
        wordLanguage: room.room.language,
        wordMiss:
            mode == ActivityInputMode.word &&
            ownWordGuess(room.activity, me)?['result'] == 'miss',
        onClose: () => _closeActivityInput(focusChat: keyboard),
      ),
      RoomCommentInput(
        fieldKey: const ValueKey('live-room-activity-composer'),
        controller: _activityText,
        focusNode: _activityFocusNode,
        hint: mode.hint(context),
        limit: mode.limit,
        sendLabel: mode.sendLabel(context),
        inDock: true,
        compact: keyboard,
        onChanged: (value) {
          if (_activeInput(voice.joined, me) != null) {
            voice.activityDraftKey = _activityInputKey;
            voice.activityDraft = value;
          }
        },
        onSend:
            voice.connected && voice.fresh && !voice.busy && !_sendingActivity
            ? () => _sendActivity(voice, me)
            : null,
      ),
    ],
  );

  @override
  void dispose() {
    _commentFocusNode.dispose();
    _activityFocusNode.dispose();
    _activityText.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LiveRoomScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _joinAttemptScheduled = false;
      _focus = LiveRoomFocus.conversation;
      _reactionsOpen = false;
      _activityInputKey = null;
      _offeredStoryTurn = null;
    }
  }

  String? _connectionLabel(BuildContext context, LiveVoice voice) {
    if (voice.roomId != id) return null;
    if (voice.joined == null && voice.busy && !voice.reconnecting) {
      return context.l.joining;
    }
    if (voice.reconnecting || (voice.connected && !voice.fresh)) {
      return context.l.reconnecting;
    }
    if (voice.connected) return null;
    if (voice.busy) return context.l.joining;
    return context.l.roomAudioDisconnected;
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
    final confirmed = await confirmRoomSessionAction(
      context,
      session,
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
      adaptiveSheet: true,
      showDragHandle: true,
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
    final confirmed = await confirmRoomSessionAction(
      context,
      voice,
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
    required Uri imageOrigin,
    required Widget composer,
    required List<SadaMenuAction> headerFallback,
    FocusNode? editorFocus,
  }) => StageActions(
    room: joined,
    currentUserId: myId,
    imageOrigin: imageOrigin,
    compact: keyboardOpen,
    hasMicroMicInvitation: voice.microMicInvite != null,
    stageInviteDeadline: voice.stageInvitationDeadline(myId),
    inlineWhileCompact: keyboardOpen,
    keyboardAction: keyboardOpen ? const RoomHideKeyboardButton() : null,
    foldKeyboardIntoMore: true,
    roomHeaderActions: headerFallback,
    compactActivityAction: _activityAction(context, voice, joined),
    composer: composer,
    editorFocus: editorFocus ?? _commentFocusNode,
    canAct: voice.connected && voice.fresh && !voice.busy,
    microphoneOn: voice.micOn,
    canPublish: voice.mayPublish,
    isMicroMicSeat: voice.isMicroMicSeat(myId),
    microMicSecondsRemaining: voice.microMicSecondsRemaining(myId),
    onJoinStage: () => voice.perform(voice.api.joinStage),
    onToggleRaisedHand: () => voice.perform(
      (roomId) => voice.api.raiseHand(roomId, !joined.raised(myId)),
    ),
    onAcceptInvite: () => voice.acceptStageInvitation(joined.room.id, myId),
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
          onPressed:
              voice.canRespondToMicroMicInvite(
                true,
                expectedInviteId: invite.id,
              )
              ? () => voice.respondToMicroMicInvite(
                  true,
                  expectedInviteId: invite.id,
                )
              : null,
        ),
        (
          label: context.l.microMicPassAction,
          icon: Icons.close,
          onPressed:
              voice.canRespondToMicroMicInvite(
                false,
                expectedInviteId: invite.id,
              )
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
      if ((joined.activity != null || joined.poll != null) &&
          availableRoomActivities(joined).isNotEmpty)
        (
          label: context.l.startActivity,
          icon: Icons.sports_esports_outlined,
          onPressed: voice.connected && voice.fresh && !voice.busy
              ? () => showRoomActivityPicker(context, voice, joined)
              : null,
        ),
      if (joined.canManage && joined.queue.isNotEmpty)
        (
          label: context.l.raisedHands,
          icon: Icons.back_hand_outlined,
          onPressed: () => _showRaisedHands(context, voice),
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
    adaptiveSheet: true,
    showDragHandle: true,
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
        adaptiveSheet: true,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: roomSheetScrollController(context),
            child: ListenableBuilder(
              listenable: voice,
              builder: (context, _) {
                final room = voice.joined;
                if (room == null || !room.canManage) {
                  return Padding(
                    padding: const EdgeInsets.all(Space.md),
                    child: Text(context.l.roomParticipantActionUnavailable),
                  );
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
    if (focus != LiveRoomFocus.activity && _activityInputKey != null) {
      _closeActivityInput();
    }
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
              : const SadaLoadingIndicator(showLabel: true),
        ),
      );
    }
    final configuration = ref.watch(configurationProvider);
    final imageOrigin = Uri.parse(configuration.userOrigin);
    final details = ref.watch(roomDetailsProvider(id));
    if (!_joinAttemptScheduled && details.asData?.value != null) {
      _joinAttemptScheduled = true;
      final requestedId = id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            id != requestedId ||
            voice.unavailableRoom?.roomId == requestedId) {
          return;
        }
        if (voice.roomId == null ||
            (voice.roomId == id &&
                !voice.connected &&
                !voice.reconnecting &&
                !voice.busy)) {
          unawaited(voice.connect(requestedId));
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
        // The session owns the reply and independent drafts across minimize,
        // reconnect and room changes. A completed activity must not keep Back
        // trapped in an empty activity view or reopen the next game.
        if (joined != null) {
          if (joined.activity == null &&
              joined.poll == null &&
              _focus == LiveRoomFocus.activity) {
            _focus = LiveRoomFocus.conversation;
          }
          if (_activityInputKey != null && _activeInput(joined, myId) == null) {
            _activityInputKey = null;
          }
        }
        final replyTo = isHere ? voice.draftReplyTo : null;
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
                      action: FilledButton(
                        onPressed: () => context.go('/rooms'),
                        child: Text(context.l.rooms),
                      ),
                    )
                  : details.hasError
                  ? RequestFeedback(
                      details.error!,
                      () => ref.invalidate(roomDetailsProvider(id)),
                    )
                  : const SadaLoadingIndicator(showLabel: true),
            ),
          );
        }
        final connectionLabel = _connectionLabel(context, voice);
        // Connection notices must survive hiding the header for the keyboard.
        final connectionAnnouncement = isHere
            ? Semantics(
                key: const ValueKey('room-header-connection-announcement'),
                container: true,
                liveRegion: true,
                label: connectionLabel ?? context.l.connected,
                child: const SizedBox.square(dimension: 1),
              )
            : null;
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final keyboardOpen = keyboardInset > 0;
        final tightKeyboard =
            joined != null && !roomHeaderFitsWithKeyboard(context);
        void minimize() =>
            context.canPop() ? context.pop() : context.go('/rooms');
        final host = joined?.role == 'HOST';
        final freshActions =
            isHere && voice.connected && voice.fresh && !voice.busy;
        final inviteInHeader =
            joined != null && !keyboardOpen && roomHeaderShowsInvite(context);
        void invite() => unawaited(_inviteSomeone(context, voice, myId));
        final leave = SadaMenuAction(
          label: context.l.roomLeave,
          icon: Icons.logout_rounded,
          onPressed: voice.busy
              ? null
              : () => unawaited(_leaveAndReturn(context, voice, myId)),
        );
        final showAudio = joined != null && voice.canSwitchAudioOutput;
        final audioInHeader = showAudio && !keyboardOpen;
        final onAudio = voice.connected && !voice.audioOutputBusy
            ? () => unawaited(showRoomAudioRoutes(context, voice))
            : null;
        final recovery = joined != null
            ? _roomRecovery(voice, joined.room.id)
            : null;
        final headerActions = [
          if (recovery != null)
            SadaMenuAction(
              label: context.l.tryAgain,
              icon: Icons.sync,
              onPressed: recovery.retry,
            ),
          if (showAudio && !audioInHeader)
            SadaMenuAction(
              label: context.l.roomAudioOutput,
              icon: Icons.speaker_group_outlined,
              onPressed: onAudio,
            ),
          if (joined != null && !inviteInHeader)
            SadaMenuAction(
              label: context.l.inviteSomeone,
              icon: Icons.group_add_outlined,
              onPressed: freshActions ? invite : null,
            ),
          if (joined != null && !joined.standings.isEmpty)
            SadaMenuAction(
              label: context.l.roomStandings,
              icon: Icons.leaderboard_outlined,
              onPressed: () => showRoomStandings(context, voice, myId),
            ),
          if (host)
            SadaMenuAction(
              label: context.l.roomSettings,
              icon: Icons.tune,
              onPressed: freshActions
                  ? () => showHostSettings(context, ref, voice, joined!)
                  : null,
            ),
          leave,
          if (host)
            SadaMenuAction(
              label: context.l.endRoomForEveryone,
              icon: Icons.power_settings_new,
              onPressed: freshActions
                  ? () => unawaited(_confirmEndRoom(context, voice))
                  : null,
              destructive: true,
            ),
        ];
        final activeInput = _activeInput(joined, myId);
        // Match web Story Chain behavior: offer the current turn automatically
        // only if there is no existing conversation draft, keyboard, or reply.
        // Dismissing the mode is respected for the remainder of this turn.
        if (joined != null &&
            activeInput == null &&
            ActivityInputMode.forRoom(joined, myId) ==
                ActivityInputMode.story &&
            joined.activityDraftKey != null &&
            _offeredStoryTurn != joined.activityDraftKey &&
            voice.connected &&
            voice.fresh &&
            !voice.busy &&
            !keyboardOpen &&
            voice.draft.trim().isEmpty &&
            replyTo == null &&
            !_commentFocusNode.hasFocus) {
          final expected = joined.activityDraftKey;
          _offeredStoryTurn = expected;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                voice.joined?.activityDraftKey == expected &&
                voice.draft.trim().isEmpty &&
                voice.draftReplyTo == null &&
                !_commentFocusNode.hasFocus &&
                MediaQuery.viewInsetsOf(context).bottom == 0) {
              _composeActivity(voice, myId, focus: false);
            }
          });
        }
        final reactionsVisible =
            isHere &&
            voice.connected &&
            voice.fresh &&
            !voice.busy &&
            _reactionsOpen;
        final dock = joined != null
            ? RoomDockSurface(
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
                      imageOrigin: imageOrigin,
                      headerFallback: tightKeyboard
                          ? [
                              SadaMenuAction(
                                label: context.l.roomMinimize,
                                icon: Icons.keyboard_arrow_down_rounded,
                                onPressed: minimize,
                              ),
                              ...headerActions,
                            ]
                          : const [],
                      editorFocus: activeInput != null
                          ? _activityFocusNode
                          : _commentFocusNode,
                      composer: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Visibility(
                            visible: activeInput == null,
                            maintainState: true,
                            child: KeyedSubtree(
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
                                  setState(() => voice.draftReplyTo = null);
                                },
                              ),
                            ),
                          ),
                          if (activeInput != null)
                            _gameComposer(
                              context,
                              voice,
                              joined,
                              myId,
                              activeInput,
                              keyboardOpen,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : null;
        return PopScope<Object?>(
          canPop:
              !reactionsVisible &&
              !keyboardOpen &&
              activeInput == null &&
              _focus == LiveRoomFocus.conversation,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (keyboardOpen) {
              dismissRoomKeyboard();
            } else if (reactionsVisible) {
              _closeReactions();
            } else if (activeInput != null) {
              _closeActivityInput();
            } else if (_focus != LiveRoomFocus.conversation) {
              _selectFocus(LiveRoomFocus.conversation);
            }
          },
          child: RoomScaffold(
            appBar: tightKeyboard && !roomHeaderFitsCompactCue(context)
                ? null
                : roomHeaderBar(
                    context,
                    compact: tightKeyboard,
                    onMinimize: tightKeyboard ? null : minimize,
                    title: RoomHeaderTitle(
                      title: room.title,
                      language: room.language,
                      count: connectionLabel != null
                          ? null
                          : joined != null
                          ? joined.speakers.length + joined.audienceCount
                          : room.count,
                      status: connectionLabel,
                      compact: tightKeyboard,
                    ),
                    actions: [
                      if (audioInHeader)
                        if (usesCupertinoRoomControls(context))
                          RoomCupertinoDockButton(
                            label: context.l.roomAudioOutput,
                            icon: Icons.speaker_group_outlined,
                            foreground: context.colors.onSurfaceVariant,
                            onPressed: onAudio,
                          )
                        else
                          IconButton(
                            tooltip: context.l.roomAudioOutput,
                            icon: const Icon(Icons.speaker_group_outlined),
                            onPressed: onAudio,
                          ),
                      if (inviteInHeader)
                        RoomHeaderButton(
                          key: const ValueKey('room-header-invite'),
                          kind: RoomHeaderAction.invite,
                          onPressed: freshActions ? invite : null,
                        ),
                      if (joined != null && !tightKeyboard)
                        RoomHeaderMenu(
                          key: ValueKey(
                            host
                                ? 'room-header-host-menu'
                                : 'room-header-guest-menu',
                          ),
                          actions: headerActions,
                        ),
                    ],
                  ),
            dock: dock == null
                ? null
                : TapRegion(
                    onTapOutside: (_) => _closeReactions(),
                    child: dock,
                  ),
            overlays: [
              if (joined != null && connectionAnnouncement != null)
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  child: connectionAnnouncement,
                ),
              if (joined != null &&
                  !keyboardOpen &&
                  voice.reactionBursts.isNotEmpty)
                PositionedDirectional(
                  end: Space.md,
                  bottom: Space.sm,
                  child: RoomReactionBursts(
                    voice,
                    key: const ValueKey('room-reaction-overlay'),
                  ),
                ),
            ],
            body: joined != null
                ? _activeRoomBody(
                    context,
                    voice: voice,
                    room: joined,
                    myId: myId,
                    nativeLanguage: profile.value!.nativeLanguage,
                    imageOrigin: imageOrigin,
                    headerHidden:
                        tightKeyboard && !roomHeaderFitsCompactCue(context),
                    connectionLabel: connectionLabel,
                    onReplySelected: (message) {
                      if (activeInput != null) _closeActivityInput();
                      if (voice.roomId != joined.room.id ||
                          voice.joined?.chatMuted != false) {
                        return;
                      }
                      setState(() => voice.draftReplyTo = message);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          _commentFocusNode.requestFocus();
                        }
                      });
                    },
                  )
                : PageBody(
                    children: [
                      ?connectionAnnouncement,
                      if (distinctRoomTopic(room.topic, title: room.title)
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
                      if (voice.busy && isHere && voice.connected)
                        const LinearProgressIndicator(),
                      if (!isHere || !voice.connected) ...[
                        const SizedBox(height: Space.lg),
                        if (voice.busy)
                          FilledButton.icon(
                            onPressed: null,
                            icon: const SizedBox.square(
                              dimension: 18,
                              child: SadaLoadingIndicator(strokeWidth: 2),
                            ),
                            label: Text(context.l.joining),
                          )
                        else if (voice.roomId == null || isHere)
                          FilledButton.icon(
                            onPressed: voice.reconnecting
                                ? null
                                : () => voice.connect(id),
                            icon: const Icon(Icons.headphones),
                            label: Text(
                              voice.reconnecting
                                  ? context.l.reconnecting
                                  : isHere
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
                      if (isHere &&
                          voice.connected &&
                          !voice.fresh &&
                          !voice.reconnecting)
                        TextButton(
                          onPressed: voice.refreshing || voice.busy
                              ? null
                              : voice.refresh,
                          child: Text(context.l.tryAgain),
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  ({VoidCallback? retry})? _roomRecovery(LiveVoice voice, String roomId) {
    if (voice.roomId != roomId || voice.reconnecting) return null;
    if (voice.connected && !voice.fresh) {
      return (
        retry: voice.refreshing || voice.busy
            ? null
            : () {
                if (voice.roomId == roomId &&
                    voice.connected &&
                    !voice.reconnecting &&
                    !voice.fresh &&
                    !voice.refreshing &&
                    !voice.busy) {
                  unawaited(voice.refresh());
                }
              },
      );
    }
    if (!voice.connected && !voice.busy) {
      return (
        retry: () {
          if (voice.roomId == roomId &&
              !voice.connected &&
              !voice.reconnecting &&
              !voice.busy) {
            unawaited(voice.connect(roomId));
          }
        },
      );
    }
    return null;
  }

  Widget _activeRoomBody(
    BuildContext context, {
    required LiveVoice voice,
    required JoinedRoom room,
    required String myId,
    required String nativeLanguage,
    required Uri imageOrigin,
    required bool headerHidden,
    required String? connectionLabel,
    required ValueChanged<RoomMessage> onReplySelected,
  }) {
    final recovery = _roomRecovery(voice, room.room.id);
    // Read from the room shell; Scaffold may remove keyboard insets from its body.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final body = RoomContentFrame(
      builder: (context, height, metrics) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: height * (keyboardOpen ? .40 : .46),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Keep a visible cue even in the smallest keyboard view
                    // where the app bar must be omitted.
                    if (headerHidden && connectionLabel != null)
                      ExcludeSemantics(
                        child: Text(
                          connectionLabel,
                          style: context.text.labelMedium,
                        ),
                      ),
                    if (recovery != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const ValueKey('room-recovery-status'),
                          onPressed: recovery.retry,
                          icon: const Icon(Icons.sync, size: 18),
                          label: Text(context.l.tryAgain),
                        ),
                      ),
                    if (room.role == 'LISTENER')
                      MicroMicInvitePrompt(
                        voice: voice,
                        compact:
                            keyboardOpen ||
                            height < 360 ||
                            SadaLayout.stacksForLargeText(context),
                      ),
                    if (!keyboardOpen)
                      if (distinctRoomTopic(
                            room.room.topic,
                            title: room.room.title,
                          )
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
                  splitLayout: metrics.split,
                  onComposeActivity:
                      ActivityInputMode.forRoom(room, myId) != null
                      ? () => _composeActivity(voice, myId)
                      : null,
                  composingActivity: _activeInput(room, myId) != null,
                  onCloseActivityComposer: _closeActivityInput,
                ),
              ),
            ),
          ],
        );
      },
    );
    return RoomKeyboardOutsideTap(
      enabled: keyboardOpen,
      editorFocus: _activeInput(room, myId) != null
          ? _activityFocusNode
          : _commentFocusNode,
      child: body,
    );
  }
}
