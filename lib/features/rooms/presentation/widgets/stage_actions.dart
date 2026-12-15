import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/expressive_toolbar.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

typedef RoomToolbarAction = ({
  String label,
  IconData icon,
  VoidCallback? onPressed,
});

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
    required this.onLeaveRoom,
    required this.reactionAction,
    required this.activityAction,
    this.secondaryActions = const [],
    this.presentMoreSheet,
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
  final VoidCallback? onLeaveRoom;
  final Widget reactionAction;
  final Widget activityAction;
  final List<RoomToolbarAction> secondaryActions;
  final Future<VoidCallback?> Function(BuildContext, WidgetBuilder)?
  presentMoreSheet;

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
    final raised = isListener && room.raised(currentUserId);
    final toggleShape = canUseMicrophone ? microphoneOn : raised && !invited;
    final (label, icon, press) = switch ((
      canUseMicrophone,
      invited,
      isListener,
      room.canManage,
      room.hasSeat,
    )) {
      (true, _, _, _, _) => (
        microphoneOn ? context.l.mute : context.l.unmute,
        microphoneOn ? Icons.mic : Icons.mic_off_outlined,
        microphoneOn || canAct ? onToggleMicrophone : null,
      ),
      (_, true, _, _, _) => (
        context.l.acceptInvite,
        Icons.record_voice_over_outlined,
        canAct ? onAcceptInvite : null,
      ),
      (_, _, true, true, true) => (
        context.l.joinStage,
        Icons.record_voice_over_outlined,
        canAct ? onJoinStage : null,
      ),
      (_, _, true, false, _) => (
        raised ? context.l.cancelHand : context.l.raiseHand,
        raised ? Icons.back_hand : Icons.back_hand_outlined,
        canAct ? onToggleRaisedHand : null,
      ),
      (_, _, true, true, false) => (
        context.l.stageAtCapacity,
        Icons.group_outlined,
        null,
      ),
      _ => (context.l.micUnavailable, Icons.mic_off_outlined, null),
    };

    final requests = room.canManage
        ? (room.snapshot['handRaiseQueue'] as List?)?.length ?? 0
        : 0;
    final moreActions = <RoomToolbarAction>[
      if (invited)
        (
          label: context.l.decline,
          icon: Icons.close,
          onPressed: canAct ? onDeclineInvite : null,
        ),
      if (isListener && !invited && room.microMic && room.hasSeat)
        (
          label: context.l.joinMicroMic,
          icon: Icons.mic_external_on,
          onPressed: canAct ? onJoinMicroMic : null,
        ),
      if (!isListener && room.role == 'SPEAKER')
        (
          label: context.l.leaveStage,
          icon: Icons.arrow_downward,
          onPressed: canAct ? onLeaveStage : null,
        ),
      if (isMicroMicSeat && microMicSecondsRemaining == 0)
        (
          label: context.l.addMicroMicTime,
          icon: Icons.more_time,
          onPressed: canAct ? onExtendMicroMic : null,
        ),
      if (room.canManage)
        (
          label: room.microMic
              ? context.l.disableMicroMic
              : context.l.microMicToggle,
          icon: room.microMic ? Icons.mic_off_outlined : Icons.mic_external_on,
          onPressed: canAct ? () => onToggleMicroMic(!room.microMic) : null,
        ),
      ...secondaryActions,
    ];
    final primaryBg = toggleShape || invited
        ? context.colors.primary
        : context.colors.primaryContainer;
    final primaryFg = toggleShape || invited
        ? context.colors.onPrimary
        : context.colors.onPrimaryContainer;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (managerAtCapacity && !invited && !microphoneOn)
          Text(context.l.stageAtCapacity, style: context.text.bodySmall),
        if (isMicroMicSeat)
          Text(switch (microMicSecondsRemaining) {
            0 => context.l.microMicTimeUp,
            final seconds? => context.l.microMicTimeLeft(seconds),
            _ => context.l.microMicSpeaker,
          }, style: context.text.bodySmall),
        SadaExpressiveToolbar(
          key: const ValueKey('room-floating-toolbar'),
          compact: MediaQuery.viewInsetsOf(context).bottom > 0,
          primary: Semantics(
            liveRegion: invited && !canUseMicrophone,
            toggled: canUseMicrophone
                ? microphoneOn
                : isListener && !room.canManage && !invited
                ? raised
                : null,
            child: Material(
              key: const ValueKey('room-primary-shape'),
              animationDuration: SadaMotion.duration(context, SadaMotion.fast),
              shape: toggleShape ? SadaShapes.large : const CircleBorder(),
              color: press == null
                  ? context.colors.surfaceContainerHigh
                  : primaryBg,
              child: IconButton(
                key: const ValueKey('room-participation'),
                tooltip: label,
                onPressed: press,
                style: IconButton.styleFrom(
                  shape: toggleShape ? SadaShapes.large : const CircleBorder(),
                  foregroundColor: primaryFg,
                ),
                icon: AnimatedSwitcher(
                  duration: SadaMotion.duration(context, SadaMotion.fast),
                  switchInCurve: SadaMotion.effectsCurve,
                  switchOutCurve: SadaMotion.effectsCurve,
                  child: Icon(icon, key: ValueKey(icon)),
                ),
              ),
            ),
          ),
          actions: [
            reactionAction,
            activityAction,
            IconButton(
              key: const ValueKey('room-toolbar-more'),
              tooltip: requests == 0
                  ? context.l.moreActions
                  : '${context.l.moreActions}, ${context.l.raisedHands}: $requests',
              onPressed: moreActions.isEmpty
                  ? null
                  : () => _showMore(context, moreActions),
              icon: Badge.count(
                count: requests,
                isLabelVisible: requests > 0,
                backgroundColor: context.colors.secondaryContainer,
                textColor: context.colors.onSecondaryContainer,
                child: const Icon(Icons.more_horiz),
              ),
            ),
          ],
          trailingAction: IconButton.filledTonal(
            key: const ValueKey('room-toolbar-leave'),
            tooltip: context.l.leave,
            style: IconButton.styleFrom(
              shape: SadaShapes.large,
              backgroundColor: context.colors.errorContainer,
              foregroundColor: context.colors.onErrorContainer,
            ),
            onPressed: onLeaveRoom,
            icon: const Icon(Icons.call_end_outlined),
          ),
        ),
      ],
    );
  }

  Future<void> _showMore(
    BuildContext context,
    List<RoomToolbarAction> actions,
  ) async {
    Widget buildSheet(BuildContext context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: Space.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in actions)
              ListTile(
                leading: Icon(action.icon),
                title: Text(action.label),
                enabled: action.onPressed != null,
                onTap: action.onPressed == null
                    ? null
                    : () => Navigator.pop(context, action.onPressed),
              ),
          ],
        ),
      ),
    );
    final selection = presentMoreSheet != null
        ? await presentMoreSheet!(context, buildSheet)
        : await showModalBottomSheet<VoidCallback>(
            context: context,
            useSafeArea: true,
            showDragHandle: true,
            isScrollControlled: true,
            builder: buildSheet,
          );
    if (context.mounted) selection?.call();
  }
}
