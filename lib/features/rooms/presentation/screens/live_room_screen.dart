import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_conversation.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_speakers.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_people.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_settings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/solo_room_keepalive.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_invite_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/micro_mic_invite.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/live_activity_panel.dart';

final roomDetailsProvider = FutureProvider.autoDispose
    .family<ListedRoom, String>(
      (ref, id) async => ListedRoom.fromJson(
        (await RoomApi(ref.watch(roomClientProvider)).room(id)).data
            as Map<String, dynamic>,
      ),
      retry: (_, _) => null,
    );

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
        builder: (c) => ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(guests.isEmpty ? c.l.leaveConfirm : c.l.chooseHost),
            ),
            for (final guest in guests.values)
              ListTile(
                title: Text(guest.name ?? c.l.participant),
                onTap: () => Navigator.pop(c, guest.id),
              ),
            if (guests.isEmpty)
              ListTile(
                title: Text(c.l.leave),
                onTap: () => Navigator.pop(c, ''),
              ),
          ],
        ),
      );
      if (result == null) return;
      successor = result.isEmpty ? null : result;
    }
    await session.leave(successor: successor);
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voice = ref.watch(liveVoiceProvider);
    final myId = ref.watch(memberProfileProvider).requireValue!.id;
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
                          builder: (context) =>
                              RoomInviteSheet(roomId: id, myId: myId),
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
                Text(room.title, style: context.text.headlineMedium),
                if (room.topic.isNotEmpty)
                  Text(room.topic, style: context.text.bodyLarge),
                const SizedBox(height: 12),
                Text(context.l.roomAttendance(room.count)),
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
                    Text(context.l.leaveCurrentRoom),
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
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      context.l.stage,
                      style: context.text.titleLarge,
                    ),
                  ),
                  StageSpeakers(
                    voice: voice,
                    room: joined,
                    currentUserId: myId,
                    imageOrigin: imageOrigin,
                  ),
                  const SizedBox(height: 16),
                  _StageActions(voice, joined, myId),
                  RoomReactions(voice),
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
        );
      },
    );
  }
}

class _StageActions extends StatelessWidget {
  const _StageActions(this.voice, this.room, this.me);
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  @override
  Widget build(BuildContext c) {
    final listener = room.role == 'LISTENER',
        enabled = voice.fresh && !voice.busy;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (listener && room.canManage && room.hasSeat)
          FilledButton.tonalIcon(
            onPressed: enabled
                ? () => voice.perform(voice.api.joinStage)
                : null,
            icon: const Icon(Icons.record_voice_over),
            label: Text(c.l.joinStage),
          ),
        if (listener && !room.canManage && !room.invited(me))
          FilledButton.tonalIcon(
            onPressed: enabled
                ? () => voice.perform(
                    (id) => voice.api.raiseHand(id, !room.raised(me)),
                  )
                : null,
            icon: const Icon(Icons.back_hand_outlined),
            label: Text(room.raised(me) ? c.l.cancelHand : c.l.raiseHand),
          ),
        if (listener && room.invited(me))
          FilledButton(
            onPressed: enabled
                ? () => voice.perform((id) => voice.api.acceptInvite(id))
                : null,
            child: Text(c.l.acceptInvite),
          ),
        if (voice.micOn ||
            (!listener && voice.mayPublish && !room.hostMuted(me)))
          FilledButton.icon(
            onPressed: voice.micOn || enabled
                ? () => voice.microphone(!voice.micOn)
                : null,
            icon: Icon(voice.micOn ? Icons.mic : Icons.mic_off),
            label: Text(voice.micOn ? c.l.mute : c.l.unmute),
          ),
        if (listener && room.invited(me))
          TextButton(
            onPressed: enabled
                ? () => voice.perform((id) => voice.api.declineInvite(id))
                : null,
            child: Text(c.l.decline),
          ),
        if (room.role == 'SPEAKER')
          TextButton(
            onPressed: enabled
                ? () => voice.perform((id) => voice.api.leaveStage(id))
                : null,
            child: Text(c.l.leaveStage),
          ),
        if (voice.isMicroMicSeat(me)) ...[
          Text(switch (voice.microMicSecondsRemaining(me)) {
            0 => c.l.microMicTimeUp,
            final seconds? => c.l.microMicTimeLeft(seconds),
            _ => c.l.microMicSpeaker,
          }),
          if (voice.microMicSecondsRemaining(me) == 0)
            FilledButton.tonalIcon(
              onPressed: enabled
                  ? () async {
                      final extended = await voice.extendMicroMic(me);
                      if (extended && c.mounted) {
                        ScaffoldMessenger.of(c).showSnackBar(
                          SnackBar(content: Text(c.l.microMicExtended)),
                        );
                      }
                    }
                  : null,
              icon: const Icon(Icons.more_time),
              label: Text(c.l.addMicroMicTime),
            ),
        ],
        if (listener && room.microMic && room.hasSeat)
          OutlinedButton(
            onPressed: enabled
                ? () => voice.perform((id) => voice.api.joinMicroMic(id))
                : null,
            child: Text(c.l.joinMicroMic),
          ),
        if (room.role == 'HOST')
          FilterChip(
            selected: room.microMic,
            label: const Text('Micro-Mic'),
            onSelected: enabled
                ? (v) => voice.perform((id) => voice.api.microMic(id, v))
                : null,
          ),
      ],
    );
  }
}
