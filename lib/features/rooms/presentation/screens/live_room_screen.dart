import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_room_details.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/solo_room_keepalive.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_invite_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_leave_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audio_output_control.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_bluetooth_permission_notice.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

class LiveRoomScreen extends ConsumerWidget {
  const LiveRoomScreen(this.id, {super.key});
  final String id;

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
      final result = await showModalBottomSheet<String>(
        context: context,
        useSafeArea: true,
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
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final details = ref.watch(roomDetailsProvider(id));
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final isHere = voice.roomId == id;
        final joined = isHere ? voice.joined : null;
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
        return Scaffold(
          appBar: AppBar(
            title: Text(languageLabel(context, room.language)),
            actions: [
              if (isHere && joined != null)
                IconButton(
                  tooltip: context.l.inviteSomeone,
                  onPressed: voice.busy || !voice.connected || !voice.fresh
                      ? null
                      : () => showModalBottomSheet<void>(
                          context: context,
                          useSafeArea: true,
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
            ],
          ),
          body: SafeArea(
            top: false,
            child: PageBody(
              children: [
                _RoomSummary(room: room),
                const SizedBox(height: Space.xl),
                if (_hasBluetoothPermissionNotice(voice)) ...[
                  RoomBluetoothPermissionNotice(
                    state: voice.bluetoothPermissionState,
                    busy: voice.bluetoothPermissionBusy,
                    onRetry: voice.retryBluetoothPermission,
                    onOpenSettings: () => _openAppSettings(context),
                  ),
                  const SizedBox(height: Space.md),
                ],
                if ((isHere || voice.roomId == null) && voice.error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(switch (voice.error) {
                      MicrophoneFailure.permissionDenied =>
                        context.l.micPermissionHelp,
                      MicrophoneFailure.unavailable => context.l.micUnavailable,
                      _ => requestMessage(context, voice.error!),
                    }),
                  ),
                if (voice.busy) const LinearProgressIndicator(),
                if (isHere && joined != null)
                  SoloRoomKeepalive(voice: voice, room: joined, myId: myId),
                if (isHere && joined?.role == 'LISTENER')
                  MicroMicInvitePrompt(voice: voice),
                if (!isHere || !voice.connected) ...[
                  const SizedBox(height: 16),
                  if (voice.roomId == null || isHere)
                    FilledButton.icon(
                      onPressed: voice.busy ? null : () => voice.connect(id),
                      icon: const Icon(Icons.headphones),
                      label: Text(
                        isHere ? context.l.reconnect : context.l.joinMuted,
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
                if (isHere && voice.connected && joined != null) ...[
                  SectionHeading(context.l.stage),
                  const SizedBox(height: Space.md),
                  StageSpeakers(
                    voice: voice,
                    room: joined,
                    currentUserId: myId,
                    imageOrigin: imageOrigin,
                  ),
                  StagePeople(
                    voice: voice,
                    room: joined,
                    currentUserId: myId,
                    imageOrigin: imageOrigin,
                  ),
                  LiveActivityPanel(voice, joined, myId),
                  LiveConversation(
                    key: ValueKey(id),
                    voice: voice,
                    room: joined,
                    myId: myId,
                  ),
                ],
                if (isHere)
                  OutlinedButton(
                    onPressed: voice.busy
                        ? null
                        : () => leave(context, voice, myId),
                    child: Text(context.l.leave),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: isHere && voice.connected && joined != null
              ? AnimatedPadding(
                  duration: SadaMotion.duration(context, SadaMotion.fast),
                  curve: SadaMotion.curve,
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
                            RoomCommentComposer(voice: voice, room: joined),
                            const SizedBox(height: Space.xs),
                            _buildStageActions(context, voice, joined, myId),
                            if (MediaQuery.viewInsetsOf(context).bottom ==
                                0) ...[
                              const SizedBox(height: Space.xs),
                              Row(
                                children: [
                                  Expanded(child: RoomReactions(voice)),
                                  if (voice.canSwitchAudioOutput) ...[
                                    const SizedBox(width: Space.xs),
                                    RoomAudioOutputControl(
                                      available: voice.canSwitchAudioOutput,
                                      speakerPreferred:
                                          voice.speakerOutputPreferred,
                                      busy: voice.audioOutputBusy,
                                      onPressed: () =>
                                          _toggleAudioOutput(context, voice),
                                    ),
                                  ],
                                ],
                              ),
                            ],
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
}

class _RoomSummary extends StatelessWidget {
  const _RoomSummary({required this.room});

  final ListedRoom room;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.primaryContainer,
    shape: SadaShapes.expressiveSurface,
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: ShapeDecoration(
                  color: context.colors.surfaceContainerLowest,
                  shape: SadaShapes.voiceGlyph,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.graphic_eq,
                  size: 28,
                  color: context.colors.primary,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.title,
                      style: context.text.headlineSmall?.copyWith(
                        color: context.colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      languageLabel(context, room.language),
                      style: context.text.labelLarge?.copyWith(
                        color: context.colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (room.topic.isNotEmpty) ...[
            const SizedBox(height: Space.md),
            Text(
              room.topic,
              style: context.text.bodyLarge?.copyWith(
                color: context.colors.onPrimaryContainer,
              ),
            ),
          ],
          const SizedBox(height: Space.md),
          Row(
            children: [
              Icon(
                Icons.headphones,
                size: 18,
                color: context.colors.onPrimaryContainer,
              ),
              const SizedBox(width: Space.sm),
              Text(
                context.l.roomAttendance(room.count),
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
