import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

class StageActions extends StatelessWidget {
  const StageActions({
    required this.room,
    required this.currentUserId,
    required this.canAct,
    required this.microphoneOn,
    required this.canPublish,
    required this.isMicroMicSeat,
    required this.microMicSecondsRemaining,
    required this.onJoinStage,
    required this.onToggleRaisedHand,
    required this.onAcceptInvite,
    required this.onToggleMicrophone,
    required this.onDeclineInvite,
    required this.onLeaveStage,
    required this.onExtendMicroMic,
    required this.onJoinMicroMic,
    required this.onToggleMicroMic,
    super.key,
  });

  final JoinedRoom room;
  final String currentUserId;
  final bool canAct;
  final bool microphoneOn;
  final bool canPublish;
  final bool isMicroMicSeat;
  final int? microMicSecondsRemaining;
  final VoidCallback onJoinStage;
  final VoidCallback onToggleRaisedHand;
  final VoidCallback onAcceptInvite;
  final VoidCallback onToggleMicrophone;
  final VoidCallback onDeclineInvite;
  final VoidCallback onLeaveStage;
  final VoidCallback onExtendMicroMic;
  final VoidCallback onJoinMicroMic;
  final ValueChanged<bool> onToggleMicroMic;

  @override
  Widget build(BuildContext context) {
    final isListener = room.role == 'LISTENER';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (isListener && room.canManage && room.hasSeat)
          FilledButton.tonalIcon(
            onPressed: canAct ? onJoinStage : null,
            icon: const Icon(Icons.record_voice_over),
            label: Text(context.l.joinStage),
          ),
        if (isListener && !room.canManage && !room.invited(currentUserId))
          FilledButton.tonalIcon(
            onPressed: canAct ? onToggleRaisedHand : null,
            icon: const Icon(Icons.back_hand_outlined),
            label: Text(
              room.raised(currentUserId)
                  ? context.l.cancelHand
                  : context.l.raiseHand,
            ),
          ),
        if (isListener && room.invited(currentUserId))
          FilledButton(
            onPressed: canAct ? onAcceptInvite : null,
            child: Text(context.l.acceptInvite),
          ),
        if (microphoneOn ||
            (!isListener && canPublish && !room.hostMuted(currentUserId)))
          FilledButton.icon(
            onPressed: microphoneOn || canAct ? onToggleMicrophone : null,
            icon: Icon(microphoneOn ? Icons.mic : Icons.mic_off),
            label: Text(microphoneOn ? context.l.mute : context.l.unmute),
          ),
        if (isListener && room.invited(currentUserId))
          TextButton(
            onPressed: canAct ? onDeclineInvite : null,
            child: Text(context.l.decline),
          ),
        if (room.role == 'SPEAKER')
          TextButton(
            onPressed: canAct ? onLeaveStage : null,
            child: Text(context.l.leaveStage),
          ),
        if (isMicroMicSeat) ...[
          Text(switch (microMicSecondsRemaining) {
            0 => context.l.microMicTimeUp,
            final seconds? => context.l.microMicTimeLeft(seconds),
            _ => context.l.microMicSpeaker,
          }),
          if (microMicSecondsRemaining == 0)
            FilledButton.tonalIcon(
              onPressed: canAct ? onExtendMicroMic : null,
              icon: const Icon(Icons.more_time),
              label: Text(context.l.addMicroMicTime),
            ),
        ],
        if (isListener && room.microMic && room.hasSeat)
          OutlinedButton(
            onPressed: canAct ? onJoinMicroMic : null,
            child: Text(context.l.joinMicroMic),
          ),
        if (room.role == 'HOST')
          FilterChip(
            selected: room.microMic,
            label: const Text('Micro-Mic'),
            onSelected: canAct ? onToggleMicroMic : null,
          ),
      ],
    );
  }
}
