import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/expressive_toolbar.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_adaptive_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_invitation_prompt.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';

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
    this.roomHeaderActions = const [],
    this.compactActivityAction,
    this.foldKeyboardIntoMore = false,
    this.compact = false,
    this.hasMicroMicInvitation = false,
    this.inlineWhileCompact = false,
    this.keyboardAction,
    this.composer,
    this.editorFocus,
    this.imageOrigin,
    this.stageInviteDeadline,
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
  final Widget? activityAction;
  final List<RoomToolbarAction> secondaryActions;
  final List<SadaMenuAction> roomHeaderActions;
  final RoomToolbarAction? compactActivityAction;
  final bool foldKeyboardIntoMore, hasMicroMicInvitation;
  final bool compact, inlineWhileCompact;
  final Widget? composer, keyboardAction;
  final FocusNode? editorFocus;
  final Uri? imageOrigin;
  final DateTime? stageInviteDeadline;
  final Future<VoidCallback?> Function(BuildContext, WidgetBuilder)?
  presentMoreSheet;

  @override
  Widget build(BuildContext context) {
    final isListener = !room.speakers.any(
      (speaker) => speaker.id == currentUserId,
    );
    final regularInvite =
        isListener && room.invited(currentUserId) && !hasMicroMicInvitation;
    final inviter = regularInvite ? room.stageInviterFor(currentUserId) : null;
    final name = inviter?.name?.trim();
    return StageInvitationPrompt(
      key: ValueKey(room.room.id),
      editorFocus: editorFocus,
      active: regularInvite,
      deadline: stageInviteDeadline,
      inviter: name == null ? null : (name: name, avatar: inviter?.avatarUrl),
      imageOrigin: imageOrigin,
      offerAutomatically: composer != null && !compact && canAct,
      hasSeat: room.hasSeat,
      onJoin: canAct && !microphoneOn ? onAcceptInvite : null,
      onDecline: canAct ? onDeclineInvite : null,
      builder: (showInvitation) => LayoutBuilder(
        builder: (context, bounds) =>
            _build(context, bounds.maxWidth, isListener, showInvitation),
      ),
    );
  }

  Widget _build(
    BuildContext context,
    double width,
    bool isListener,
    VoidCallback showInvitation,
  ) {
    final managerAtCapacity = isListener && room.canManage && !room.hasSeat;
    final invited = isListener && room.invited(currentUserId);
    final canUseMicrophone =
        microphoneOn ||
        (!isListener && canPublish && !room.hostMuted(currentUserId));
    final raised = isListener && room.raised(currentUserId);
    final micAtRight = !isListener || microphoneOn;
    final canReturnToAudience = !isListener && room.role == 'SPEAKER';
    final floatingWidthWithReturn =
        SadaExpressiveToolbar.primaryExtent * 2 +
        SadaExpressiveToolbar.actionExtent * (activityAction == null ? 3 : 4) +
        Space.sm +
        2 * Space.xs;
    final phoneDock = composer != null && width < 468;
    // A stable access rule shared with the preview, independent of draft text.
    final foldActivity =
        compactActivityAction != null &&
        !roomActivityFitsDock(
          width: width,
          keyboardOpen: compact,
          largeText: SadaLayout.stacksForLargeText(context),
          hasReturnAction: canReturnToAudience,
        );
    final foldKeyboard = phoneDock && foldKeyboardIntoMore;
    final returnShortcut =
        canReturnToAudience &&
        !compact &&
        (composer != null || width >= floatingWidthWithReturn);
    final returnToAudience = RoomReturnToAudienceButton(
      onPressed: canAct ? onLeaveStage : null,
    );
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
      (_, true, _, _, final hasSeat) => (
        hasSeat ? context.l.acceptInvite : context.l.stageAtCapacity,
        roomJoinStageIcon,
        canAct && !hasMicroMicInvitation ? showInvitation : null,
      ),
      (_, _, true, true, true) => (
        context.l.joinStage,
        roomJoinStageIcon,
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
      _ => (
        room.hostMuted(currentUserId)
            ? context.l.roomBannerMutedByHost
            : context.l.micUnavailable,
        Icons.mic_off_outlined,
        null,
      ),
    };

    final requests = room.canManage
        ? (room.snapshot['handRaiseQueue'] as List?)?.length ?? 0
        : 0;
    final moreActions = <RoomToolbarAction>[
      if (foldKeyboard && keyboardAction != null)
        (
          label: context.l.roomHideKeyboard,
          icon: Icons.keyboard_hide_outlined,
          onPressed: dismissRoomKeyboard,
        ),
      if (invited && !hasMicroMicInvitation && (compact || composer == null))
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
      // Preserve the primary row where a direct shortcut would take too much room.
      if (!returnShortcut && canReturnToAudience)
        (
          label: context.l.roomBackToAudience,
          icon: roomBackToAudienceIcon,
          onPressed: canAct ? onLeaveStage : null,
        ),
      if (isMicroMicSeat && !isListener)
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
      if (foldActivity && compactActivityAction != null) compactActivityAction!,
      ...secondaryActions,
    ];
    final more = IconButton(
      key: const ValueKey('room-toolbar-more'),
      tooltip: requests == 0
          ? context.l.moreActions
          : '${context.l.moreActions}, ${context.l.raisedHands}: $requests',
      onPressed: moreActions.isEmpty && roomHeaderActions.isEmpty
          ? null
          : () => _showMore(context, moreActions),
      icon: Badge.count(
        count: requests,
        isLabelVisible: requests > 0,
        backgroundColor: context.colors.secondaryContainer,
        textColor: context.colors.onSecondaryContainer,
        child: const Icon(Icons.more_horiz),
      ),
    );
    final leave = IconButton.filledTonal(
      key: const ValueKey('room-toolbar-leave'),
      tooltip: context.l.leave,
      style: IconButton.styleFrom(
        shape: SadaShapes.large,
        backgroundColor: context.colors.surfaceContainerHigh,
        foregroundColor: context.colors.onSurface,
      ),
      onPressed: onLeaveRoom,
      icon: const Icon(Icons.call_end_outlined),
    );
    final status = <Widget>[
      if (managerAtCapacity && !invited && !microphoneOn)
        Text(context.l.stageAtCapacity, style: context.text.bodySmall),
      if (isMicroMicSeat && !isListener)
        MicroMicTurnStatus(
          seconds: microMicSecondsRemaining,
          canExtend: canAct,
          compact: compact,
          onExtend: onExtendMicroMic,
        ),
    ];
    Widget participation({bool showLabel = false}) => RoomParticipationButton(
      label: label,
      icon: icon,
      onPressed: press,
      attention: invited && !canUseMicrophone,
      prominent: isListener && room.canManage && room.hasSeat && !invited,
      showLabel: showLabel,
      onAccentSurface: composer != null,
      toggled: canUseMicrophone
          ? microphoneOn
          : isListener && !room.canManage && !invited
          ? raised
          : null,
    );
    final entry = composer;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...status,
        if (entry != null)
          LayoutBuilder(
            builder: (context, bounds) {
              final standardText =
                  MediaQuery.textScalerOf(context).scale(16) <= 19;
              final inline = phoneDock
                  ? standardText &&
                        bounds.maxWidth >=
                            (!foldActivity && activityAction != null
                                ? 390
                                : 340)
                  : compact
                  ? inlineWhileCompact && bounds.maxWidth >= 480
                  : standardText && bounds.maxWidth >= 500;
              final showLabel =
                  !compact &&
                  !usesCupertinoRoomControls(context) &&
                  !phoneDock &&
                  isListener &&
                  !invited &&
                  !room.canManage &&
                  (!inline || bounds.maxWidth >= 620) &&
                  MediaQuery.textScalerOf(context).scale(16) <= 19 &&
                  bounds.maxWidth >= 344;
              Widget control(Widget child) => SizedBox.square(
                dimension: SadaExpressiveToolbar.actionExtent,
                child: child,
              );
              final primary = SizedBox(
                height: SadaExpressiveToolbar.primaryExtent,
                width: showLabel ? 140 : SadaExpressiveToolbar.primaryExtent,
                child: participation(showLabel: showLabel),
              );
              final actions = [
                if (returnShortcut) control(returnToAudience),
                control(reactionAction),
                if (!compact && !foldActivity)
                  if (activityAction case final activity?) control(activity),
                if (moreActions.isNotEmpty || roomHeaderActions.isNotEmpty)
                  control(more),
                if (!foldKeyboard)
                  if (keyboardAction case final hideKeyboard?)
                    control(hideKeyboard),
                if (onLeaveRoom != null) control(leave),
              ];
              return Material(
                key: const ValueKey('room-composer-dock'),
                color: context.colors.primaryContainer,
                borderRadius: BorderRadius.circular(
                  inline ? SadaRadii.extraLarge : SadaRadii.large,
                ),
                child: Padding(
                  padding: EdgeInsets.all(compact ? Space.xxs : Space.xs),
                  child: inline
                      ? Row(
                          textDirection: micAtRight ? TextDirection.ltr : null,
                          children: [
                            if (micAtRight) ...actions else primary,
                            const SizedBox(width: Space.xs),
                            Expanded(child: entry),
                            const SizedBox(width: Space.xs),
                            if (micAtRight) primary else ...actions,
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            entry,
                            if (micAtRight)
                              Row(
                                textDirection: TextDirection.ltr,
                                spacing: Space.sm,
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      textDirection: TextDirection.ltr,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: actions,
                                    ),
                                  ),
                                  primary,
                                ],
                              )
                            else
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [primary, ...actions],
                              ),
                          ],
                        ),
                ),
              );
            },
          )
        else
          SadaExpressiveToolbar(
            key: const ValueKey('room-floating-toolbar'),
            compact: compact,
            pinPrimaryRight: micAtRight,
            primary: participation(),
            actions: [
              if (returnShortcut) returnToAudience,
              if (!compact) reactionAction,
              if (!compact && !foldActivity) ?activityAction,
              more,
            ],
            trailingAction: leave,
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
            if (actions.isNotEmpty && roomHeaderActions.isNotEmpty)
              const Divider(),
            for (final action in roomHeaderActions)
              ListTile(
                iconColor: action.destructive && action.onPressed != null
                    ? context.colors.error
                    : null,
                textColor: action.destructive && action.onPressed != null
                    ? context.colors.error
                    : null,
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

/// The timer is advisory: only the confirmed server snapshot changes the seat.
class MicroMicTurnStatus extends StatelessWidget {
  const MicroMicTurnStatus({
    super.key,
    required this.seconds,
    required this.canExtend,
    required this.compact,
    required this.onExtend,
  });

  final int? seconds;
  final bool canExtend, compact;
  final VoidCallback onExtend;

  @override
  Widget build(BuildContext context) {
    final urgent = seconds != null && seconds! <= 5;
    final tone = SadaAccent.coral.colors(context.colors);
    final label = switch (seconds) {
      0 => context.l.microMicTimeUp,
      final remaining? => context.l.microMicTimeLeft(remaining),
      _ => context.l.microMicSpeaker,
    };
    return Material(
      color: urgent ? tone.container : context.colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(SadaRadii.large),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xxs,
        ),
        child: Row(
          children: [
            Icon(
              Icons.timer_outlined,
              size: 18,
              color: urgent
                  ? tone.onContainer
                  : context.colors.onSurfaceVariant,
            ),
            const SizedBox(width: Space.xs),
            Expanded(
              child: Semantics(
                liveRegion: seconds == 0,
                child: Text(
                  compact && seconds == 0 ? context.l.microMicTurnEnded : label,
                  style: context.text.bodySmall?.copyWith(
                    color: urgent ? tone.onContainer : context.colors.onSurface,
                  ),
                ),
              ),
            ),
            if (urgent)
              Tooltip(
                message: context.l.addMicroMicTime,
                child: TextButton(
                  key: const ValueKey('room-extend-micro-mic'),
                  onPressed: canExtend ? onExtend : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: tone.onContainer,
                    padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                  ),
                  child: Text(context.l.microMicAddShort),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
