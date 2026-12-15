import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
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
    final invited = isListener && room.invited(currentUserId);
    final canUseMicrophone =
        microphoneOn ||
        (!isListener && canPublish && !room.hostMuted(currentUserId));
    final Widget? primaryAction;
    if (invited) {
      primaryAction = FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 52)),
        onPressed: canAct ? onAcceptInvite : null,
        child: Text(context.l.acceptInvite),
      );
    } else if (isListener && room.canManage && room.hasSeat) {
      primaryAction = FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 52)),
        onPressed: canAct ? onJoinStage : null,
        icon: const Icon(Icons.record_voice_over),
        label: Text(context.l.joinStage),
      );
    } else if (isListener) {
      primaryAction = FilledButton.tonalIcon(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 52)),
        onPressed: canAct ? onToggleRaisedHand : null,
        icon: const Icon(Icons.back_hand_outlined),
        label: Text(
          room.raised(currentUserId)
              ? context.l.cancelHand
              : context.l.raiseHand,
        ),
      );
    } else if (canUseMicrophone) {
      primaryAction = FilledButton.icon(
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(48, 56)),
        ),
        onPressed: microphoneOn || canAct ? onToggleMicrophone : null,
        icon: AnimatedSwitcher(
          duration: SadaMotion.duration(context, SadaMotion.fast),
          switchInCurve: SadaMotion.effectsCurve,
          switchOutCurve: SadaMotion.effectsCurve,
          child: Icon(
            microphoneOn ? Icons.mic : Icons.mic_off,
            key: ValueKey(microphoneOn),
          ),
        ),
        label: Text(microphoneOn ? context.l.mute : context.l.unmute),
      );
    } else {
      primaryAction = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (primaryAction != null) ...[
          SizedBox(width: double.infinity, child: primaryAction),
          const SizedBox(height: Space.sm),
        ],
        if (isMicroMicSeat)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: Text(switch (microMicSecondsRemaining) {
              0 => context.l.microMicTimeUp,
              final seconds? => context.l.microMicTimeLeft(seconds),
              _ => context.l.microMicSpeaker,
            }),
          ),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            if (invited)
              TextButton(
                onPressed: canAct ? onDeclineInvite : null,
                child: Text(context.l.decline),
              ),
            if (isListener && !invited && room.microMic && room.hasSeat)
              OutlinedButton.icon(
                onPressed: canAct ? onJoinMicroMic : null,
                icon: const Icon(Icons.mic_external_on),
                label: Text(context.l.joinMicroMic),
              ),
            if (room.role == 'SPEAKER')
              TextButton(
                onPressed: canAct ? onLeaveStage : null,
                child: Text(context.l.leaveStage),
              ),
            if (isMicroMicSeat && microMicSecondsRemaining == 0)
              FilledButton.tonalIcon(
                onPressed: canAct ? onExtendMicroMic : null,
                icon: const Icon(Icons.more_time),
                label: Text(context.l.addMicroMicTime),
              ),
            if (room.role == 'HOST')
              FilterChip(
                selected: room.microMic,
                label: Text(context.l.microMicToggle),
                onSelected: canAct ? onToggleMicroMic : null,
              ),
          ],
        ),
      ],
    );
  }
}
