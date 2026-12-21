import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/leave_live_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_return_bar.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_cue.dart';

/// Persistent player for a minimized live room. The app-scoped voice session
/// owns every state transition; this widget does not join, poll, or publish.
class LiveInRoomBanner extends ConsumerWidget {
  const LiveInRoomBanner({
    required this.voice,
    this.path,
    this.compact = false,
    this.includeBottomInset = true,
    super.key,
  });

  final LiveVoice voice;
  final String? path;
  final bool compact, includeBottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myId = ref.watch(memberProfileProvider).asData?.value?.id;
    final imageOrigin = Uri.tryParse(
      ref.watch(configurationProvider).userOrigin,
    );
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final roomId = voice.roomId;
        if (roomId == null || path == '/room/$roomId') {
          return const SizedBox.shrink();
        }
        final joined = voice.joined?.room.id == roomId ? voice.joined : null;
        final localMicOn = voice.micOn;
        final hostMuted = myId != null && joined?.hostMuted(myId) == true;
        final onStage =
            myId != null &&
            joined != null &&
            joined.role != 'LISTENER' &&
            joined.speakers.any((speaker) => speaker.id == myId);
        final canPublish = onStage && voice.mayPublish;
        // A live local mic must always be stoppable, even if a permission or
        // connection transition has not yet finished. Unmute is fail-closed.
        final showMic =
            localMicOn ||
            hostMuted ||
            canPublish ||
            (onStage && !voice.connected);
        final canToggleMic =
            localMicOn ||
            (canPublish &&
                !hostMuted &&
                voice.connected &&
                voice.fresh &&
                !voice.busy);

        final (connectionIcon, connectionLabel, connectionColor) = switch ((
          voice.reconnecting,
          voice.connected,
          voice.busy,
          joined != null,
          voice.error != null,
        )) {
          (true, _, _, _, _) => (
            Icons.sync,
            context.l.reconnecting,
            context.colors.onSurfaceVariant,
          ),
          (_, true, _, _, _) => (
            Icons.sensors,
            context.l.connected,
            context.colors.primary,
          ),
          (_, _, true, _, _) => (
            Icons.sync,
            context.l.joining,
            context.colors.onSurfaceVariant,
          ),
          (_, _, _, true, _) => (
            Icons.wifi_off,
            context.l.roomBannerAudioLost,
            context.colors.error,
          ),
          (_, _, _, _, true) => (
            Icons.wifi_off,
            context.l.roomBannerAudioFailed,
            context.colors.error,
          ),
          _ => (
            Icons.headset_off,
            context.l.roomBannerAudioNotConnected,
            context.colors.onSurfaceVariant,
          ),
        };

        final micLabel = localMicOn
            ? context.l.mute
            : hostMuted
            ? context.l.roomBannerMutedByHost
            : !voice.connected
            ? (voice.reconnecting || voice.busy
                  ? context.l.roomBannerMicConnecting
                  : context.l.roomBannerMicDisconnected)
            : !voice.fresh || voice.busy
            ? context.l.roomBannerMicWaiting
            : context.l.unmute;
        final micStatus = localMicOn
            ? context.l.micOn
            : !voice.connected
            ? null
            : hostMuted
            ? context.l.roomBannerMutedByHost
            : !voice.fresh
            ? context.l.roomBannerMicWaiting
            : canPublish
            ? context.l.micOff
            : context.l.listeners;

        // Prefer the current host ID and roster over possibly older room
        // directory metadata (for example during host handoff).
        final hostId = joined?.hostId;
        final host = joined?.speakers
            .where((speaker) => speaker.id == hostId)
            .firstOrNull;
        final sameHost = joined?.room.hostId == hostId;
        final hostName =
            host?.name ??
            (sameHost ? joined?.room.host : null) ??
            context.l.host;
        final hostAvatar =
            host?.avatarUrl ?? (sameHost ? joined?.room.hostAvatarUrl : null);
        final hostPath = hostId == null
            ? null
            : '/people/${Uri.encodeComponent(hostId)}';

        return RoomReturnBar(
          key: const ValueKey('live-room-return-bar'),
          includeBottomInset: includeBottomInset,
          compact: compact,
          title: joined?.room.title ?? context.l.returnRoom,
          icon: voice.connected ? Icons.graphic_eq : Icons.headset_off,
          decorateWaveform: joined == null
              ? null
              : (waveform) => ListenableBuilder(
                  listenable: Listenable.merge([
                    for (final speaker in joined.speakers)
                      voice.participantListenable(speaker.id),
                  ]),
                  child: waveform,
                  builder: (context, child) {
                    final speaking = joined.speakers.any(
                      (speaker) =>
                          isAudibleRoomSpeaker(voice, joined, speaker.id),
                    );
                    return Semantics(
                      label: speaking ? context.l.speaking : null,
                      child: RoomSpeakingCue(
                        key: const ValueKey('mini-room-speaking'),
                        speaking: speaking,
                        child: child!,
                      ),
                    );
                  },
                ),
          onReturn: () {
            if (voice.roomId == roomId) {
              context.push('/room/${Uri.encodeComponent(roomId)}');
            }
          },
          hostAction: hostPath == null || path == hostPath
              ? null
              : IconButton(
                  key: const ValueKey('mini-room-host'),
                  tooltip: context.l.roomBannerHostProfile(hostName),
                  onPressed: () {
                    if (voice.roomId == roomId &&
                        voice.joined?.hostId == hostId) {
                      context.push(hostPath);
                    }
                  },
                  style: IconButton.styleFrom(
                    backgroundColor: context.colors.secondaryContainer,
                    shape: CircleBorder(
                      side: BorderSide(color: context.colors.outlineVariant),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  icon: ExcludeSemantics(
                    child: PersonAvatar(
                      hostName,
                      radius: Space.page,
                      imageUrl: hostAvatar,
                      imageOrigin: imageOrigin,
                    ),
                  ),
                ),
          status: Wrap(
            spacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                liveRegion: true,
                child: SadaStatusCue(
                  icon: connectionIcon,
                  label: connectionLabel,
                  color: connectionColor,
                ),
              ),
              if (micStatus != null)
                Text(
                  micStatus,
                  style: context.text.labelMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          actions: [
            if (showMic)
              RoomReturnAction(
                buttonKey: const ValueKey('mini-room-mic'),
                tooltip: micLabel,
                icon: localMicOn ? Icons.mic : Icons.mic_off_outlined,
                active: localMicOn,
                onPressed: canToggleMic
                    ? () {
                        if (voice.roomId != roomId ||
                            voice.micOn != localMicOn) {
                          return;
                        }
                        voice.microphone(!localMicOn);
                      }
                    : null,
              ),
            if (myId != null)
              RoomReturnAction(
                buttonKey: const ValueKey('mini-room-leave'),
                tooltip: context.l.leave,
                icon: Icons.call_end_outlined,
                onPressed: voice.busy
                    ? null
                    : () async {
                        final confirmed = await confirmAction(
                          context,
                          context.l.leaveConfirm,
                          action: context.l.leave,
                          isDestructive: true,
                        );
                        if (confirmed &&
                            context.mounted &&
                            voice.roomId == roomId) {
                          await leaveLiveRoom(context, voice, myId);
                        }
                      },
              ),
          ],
        );
      },
    );
  }
}
