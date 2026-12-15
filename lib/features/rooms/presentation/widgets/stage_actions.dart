import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

enum _StageExtra { joinMicroMic, leaveStage, extendMicroMic, toggleMicroMic }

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
    this.mediaControls = const [],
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
  final List<Widget> mediaControls;

  @override
  Widget build(BuildContext context) {
    final isListener = !room.speakers.any(
      (speaker) => speaker.id == currentUserId,
    );
    final managerAtCapacity = isListener && room.canManage && !room.hasSeat;
    final invited = isListener && room.invited(currentUserId);
    final canUseMicrophone =
        microphoneOn ||
        (!isListener && canPublish && !room.hostMuted(currentUserId));
    final Widget? primaryAction;
    if (canUseMicrophone) {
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
    } else if (invited) {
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
    } else if (isListener && !room.canManage) {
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
    } else {
      primaryAction = null;
    }

    final extras = <_StageExtra, (String, IconData, VoidCallback)>{
      if (isListener && !invited && room.microMic && room.hasSeat)
        _StageExtra.joinMicroMic: (
          context.l.joinMicroMic,
          Icons.mic_external_on,
          onJoinMicroMic,
        ),
      if (!isListener && room.role == 'SPEAKER')
        _StageExtra.leaveStage: (
          context.l.leaveStage,
          Icons.arrow_downward,
          onLeaveStage,
        ),
      if (isMicroMicSeat && microMicSecondsRemaining == 0)
        _StageExtra.extendMicroMic: (
          context.l.addMicroMicTime,
          Icons.more_time,
          onExtendMicroMic,
        ),
      if (room.canManage)
        _StageExtra.toggleMicroMic: (
          room.microMic ? context.l.disableMicroMic : context.l.microMicToggle,
          room.microMic ? Icons.mic_off_outlined : Icons.mic_external_on,
          () => onToggleMicroMic(!room.microMic),
        ),
    };
    final shortcuts = [
      ...mediaControls,
      if (extras.isNotEmpty)
        PopupMenuButton<_StageExtra>(
          tooltip: context.l.moreActions,
          enabled: canAct,
          icon: const Icon(Icons.more_horiz),
          onSelected: (choice) => extras[choice]?.$3.call(),
          itemBuilder: (context) => [
            for (final entry in extras.entries)
              PopupMenuItem(
                value: entry.key,
                child: Row(
                  children: [
                    Icon(entry.value.$2),
                    const SizedBox(width: Space.sm),
                    Flexible(child: Text(entry.value.$1)),
                  ],
                ),
              ),
          ],
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (managerAtCapacity && !invited && !microphoneOn)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: Text(
              context.l.stageAtCapacity,
              style: context.text.bodySmall,
            ),
          ),
        if (isMicroMicSeat)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: Text(switch (microMicSecondsRemaining) {
              0 => context.l.microMicTimeUp,
              final seconds? => context.l.microMicTimeLeft(seconds),
              _ => context.l.microMicSpeaker,
            }, style: context.text.bodySmall),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final primary = primaryAction == null
                ? null
                : Semantics(
                    liveRegion: invited && !canUseMicrophone,
                    toggled: canUseMicrophone ? microphoneOn : null,
                    child: primaryAction,
                  );
            if (primary != null &&
                shortcuts.isNotEmpty &&
                !SadaLayout.stacksForLargeText(context, at: 14) &&
                constraints.maxWidth >=
                    148 + shortcuts.length * (Space.xxxxl + Space.xs)) {
              return Row(
                children: [
                  Expanded(child: primary),
                  for (final shortcut in shortcuts) ...[
                    const SizedBox(width: Space.xs),
                    shortcut,
                  ],
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (primary != null) primary,
                if (primary != null && shortcuts.isNotEmpty)
                  const SizedBox(height: Space.xs),
                if (shortcuts.isNotEmpty)
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    children: shortcuts,
                  ),
              ],
            );
          },
        ),
        if (invited)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.square(Space.xxxxl),
              ),
              onPressed: canAct ? onDeclineInvite : null,
              child: Text(context.l.decline),
            ),
          ),
      ],
    );
  }
}
