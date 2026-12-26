import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_adaptive_layout.dart';

/// Single Ocean-toned capsule dock for mobile live voice rooms (< 768px):
/// - Listeners use the leading participation action; speakers mute on the right.
/// - Middle: lighter inset message field with tools that fit the available width
/// - Activity access is independent of the draft; the tools menu carries it
///   whenever the composer or keyboard needs the available width.
class LiveRoomDock extends StatefulWidget {
  const LiveRoomDock({
    required this.fieldKey,
    required this.controller,
    this.onChanged,
    required this.onSend,
    required this.onStage,
    required this.muted,
    required this.handRaised,
    required this.onToggleMic,
    required this.onToggleHand,
    this.onReturnToAudience,
    this.onOpenGames,
    this.activityLabel,
    this.activityIcon,
    this.onOpenReactions,
    this.reactionsOpen = false,
    this.onOpenGif,
    this.chatMutedReason,
    this.focusNode,
    this.contextBanner,
    this.participationOverride,
    this.showStartAction = true,
    this.handOnly = false,
    this.keyboardOpen = false,
    this.roomActions = const [],
    this.inputHint,
    this.inputLimit = roomCommentLimit,
    this.sendLabel,
    super.key,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String? inputHint, sendLabel;
  final int inputLimit;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback onSend;
  final bool onStage;
  final bool muted;
  final bool handRaised;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleHand;
  final VoidCallback? onReturnToAudience;
  final VoidCallback? onOpenGames;
  final String? activityLabel;
  final IconData? activityIcon;
  final VoidCallback? onOpenReactions;
  final bool reactionsOpen;
  final VoidCallback? onOpenGif;
  final String? chatMutedReason;
  final Widget? contextBanner, participationOverride;
  final bool showStartAction;
  final bool handOnly, keyboardOpen;
  final List<SadaMenuAction> roomActions;

  @override
  State<LiveRoomDock> createState() => _LiveRoomDockState();
}

class _LiveRoomDockState extends State<LiveRoomDock> {
  final _internalFocusNode = FocusNode(debugLabel: 'Live room composer');
  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode;
  @override
  void dispose() {
    _internalFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => _layout(context, bounds.maxWidth),
  );

  Widget _layout(BuildContext context, double availableWidth) {
    final colors = context.colors;
    final ocean = SadaAccent.ocean.colors(colors);
    final veryNarrow = availableWidth <= 384;
    final chatMuted = widget.chatMutedReason != null;
    final directActivity =
        widget.onOpenGames != null &&
        roomActivityFitsDock(
          width: availableWidth,
          keyboardOpen: widget.keyboardOpen,
          largeText: SadaLayout.stacksForLargeText(context),
          hasReturnAction: widget.onReturnToAudience != null,
        );
    final activityLabel = widget.activityLabel ?? context.l.startActivity;
    final activityIcon = widget.activityIcon ?? Icons.sports_esports_outlined;
    final foldedActions = [
      if (widget.onOpenGames != null && !directActivity)
        SadaMenuAction(
          label: activityLabel,
          icon: activityIcon,
          onPressed: widget.onOpenGames,
        ),
      ...widget.roomActions,
    ];
    // On the smallest keyboard viewports, microphone and send stay direct.
    // The existing tools menu can carry the less frequent return action.
    final returnInTools =
        widget.keyboardOpen &&
        !chatMuted &&
        widget.onOpenGif != null &&
        widget.onReturnToAudience != null &&
        availableWidth < SadaBreakpoints.extraCompact - 2 * Space.sm;
    // Reserve room for writing after GIFs, reactions, Send, the keyboard and
    // stage controls. Fold Hide keyboard if the direct shortcut crowds it.
    final actionSlots =
        3 +
        (widget.onOpenReactions == null ? 0 : 1) +
        (widget.showStartAction ? 1 : 0) +
        (widget.onReturnToAudience == null || returnInTools ? 0 : 1);
    // Estimate a short readable run using the actual platform editor style,
    // rather than a fixed font size shared by neither compact text role.
    final writingWidth =
        MediaQuery.textScalerOf(context)
            .scale(context.text.bodyMedium?.fontSize ?? 14) *
        7.5;
    final hideKeyboardInTools =
        widget.keyboardOpen &&
        !chatMuted &&
        widget.onOpenGif != null &&
        (returnInTools ||
            availableWidth <
                writingWidth + actionSlots * Space.xxxxl + Space.sm);

    final Widget startAction;
    if (widget.participationOverride case final control?) {
      startAction = control;
    } else if (widget.onStage) {
      final isLive = !widget.muted;
      final micLabel = isLive ? context.l.mute : context.l.unmute;
      final micIcon = isLive ? Icons.mic : Icons.mic_off_outlined;
      final micBackground = isLive ? ocean.ink : colors.surfaceContainerHighest;
      final micForeground = isLive ? colors.onPrimary : colors.onSurfaceVariant;
      void toggleMic() {
        HapticFeedback.selectionClick();
        widget.onToggleMic();
      }

      startAction = usesCupertinoRoomControls(context)
          ? RoomCupertinoDockButton(
              key: const ValueKey('room-dock-mic'),
              label: micLabel,
              icon: micIcon,
              foreground: micForeground,
              background: micBackground,
              toggled: isLive,
              onPressed: toggleMic,
            )
          : IconButton.filledTonal(
              key: const ValueKey('room-dock-mic'),
              tooltip: micLabel,
              isSelected: isLive,
              onPressed: toggleMic,
              icon: const Icon(Icons.mic_off_outlined, size: 20),
              selectedIcon: const Icon(Icons.mic, size: 20),
              style: IconButton.styleFrom(
                sizeVariant: ButtonSizeVariant.small,
                shapeVariant: ButtonShapeVariant.round,
                minimumSize: roomDockButtonSize,
                fixedSize: roomDockButtonSize,
                visualDensity: VisualDensity.standard,
                tapTargetSize: MaterialTapTargetSize.padded,
                backgroundColor: micBackground,
                foregroundColor: micForeground,
                animationDuration: SadaMotion.duration(
                  context,
                  SadaMotion.fast,
                ),
              ),
            );
    } else {
      final handLabel = widget.handRaised
          ? context.l.cancelHand
          : context.l.raiseHand;
      final handIcon = widget.handRaised
          ? Icons.back_hand
          : Icons.back_hand_outlined;
      if (usesCupertinoRoomControls(context)) {
        startAction = RoomCupertinoDockButton(
          key: const ValueKey('room-dock-hand'),
          label: handLabel,
          icon: handIcon,
          toggled: widget.handRaised,
          foreground: widget.handRaised ? colors.onPrimary : colors.onSurface,
          background: widget.handRaised ? ocean.ink : colors.surface,
          onPressed: () {
            HapticFeedback.selectionClick();
            widget.onToggleHand();
          },
        );
      } else if (veryNarrow || widget.handOnly || directActivity) {
        startAction = IconButton.filledTonal(
          key: const ValueKey('room-dock-hand'),
          tooltip: handLabel,
          isSelected: widget.handRaised,
          selectedIcon: Icon(handIcon, size: 22),
          onPressed: () {
            HapticFeedback.selectionClick();
            widget.onToggleHand();
          },
          icon: Icon(handIcon, size: 22),
          style: IconButton.styleFrom(
            sizeVariant: ButtonSizeVariant.small,
            shapeVariant: ButtonShapeVariant.round,
            minimumSize: roomDockButtonSize,
            fixedSize: roomDockButtonSize,
            tapTargetSize: MaterialTapTargetSize.padded,
            animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            backgroundColor: widget.handRaised
                ? ocean.ink
                : colors.surfaceContainerLowest,
            foregroundColor: widget.handRaised
                ? colors.onPrimary
                : colors.onSurface,
          ),
        );
      } else {
        startAction = TextButton.icon(
          key: const ValueKey('room-dock-hand'),
          onPressed: () {
            HapticFeedback.selectionClick();
            widget.onToggleHand();
          },
          icon: Icon(handIcon, size: 18),
          label: Text(handLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: Space.sm),
            shape: const StadiumBorder(),
            backgroundColor: widget.handRaised
                ? ocean.ink
                : colors.surfaceContainerLowest,
            foregroundColor: widget.handRaised
                ? colors.onPrimary
                : colors.onSurface,
          ),
        );
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.contextBanner case final banner?)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: banner,
          ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, _) {
            final hasText = value.text.trim().isNotEmpty;
            final showSend = hasText && !chatMuted;
            final sendAvailable =
                showSend && value.text.characters.length <= widget.inputLimit;

            return Material(
              key: const ValueKey('live-room-dock'),
              color: ocean.container,
              shape: SadaShapes.extraLarge,
              child: Padding(
                padding: const EdgeInsets.all(Space.xxs),
                child: Row(
                  // Anchor the two seat actions on opposite physical edges.
                  // Child text and the composer's accessories keep their locale.
                  textDirection: widget.onStage ? TextDirection.ltr : null,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 2,
                  children: [
                    if (widget.showStartAction && !widget.onStage) startAction,
                    if (!returnInTools)
                      if (widget.onReturnToAudience case final onReturn?)
                        RoomReturnToAudienceButton(
                          onPressed: onReturn,
                          compact: true,
                        ),
                    Expanded(
                      key: const ValueKey('room-dock-composer-slot'),
                      child: RoomCommentInput(
                        fieldKey: widget.fieldKey,
                        controller: widget.controller,
                        focusNode: _focusNode,
                        onChanged: widget.onChanged,
                        onSend: chatMuted ? null : widget.onSend,
                        disabledReason: widget.chatMutedReason,
                        inDock: true,
                        compact: widget.keyboardOpen,
                        hint: widget.inputHint,
                        limit: widget.inputLimit,
                        sendLabel: widget.sendLabel,
                        showSend: false,
                        attachmentAction:
                            (!chatMuted && widget.onOpenGif != null) ||
                                foldedActions.isNotEmpty
                            ? RoomCommentTools(
                                onOpenGif: chatMuted ? null : widget.onOpenGif,
                                offerKeyboardDismiss: hideKeyboardInTools,
                                menuLabel: foldedActions.isNotEmpty
                                    ? context.l.moreActions
                                    : null,
                                additionalActions: [
                                  if (returnInTools)
                                    SadaMenuAction(
                                      label: context.l.roomBackToAudience,
                                      icon: roomBackToAudienceIcon,
                                      onPressed: widget.onReturnToAudience,
                                    ),
                                  ...foldedActions,
                                ],
                              )
                            : null,
                        reactionAction: widget.onOpenReactions == null
                            ? null
                            : RoomReactionShortcut(
                                onPressed: widget.onOpenReactions,
                                selected: widget.reactionsOpen,
                              ),
                      ),
                    ),
                    if (showSend)
                      RoomCommentSendButton(
                        label: widget.sendLabel,
                        onSend: sendAvailable
                            ? () {
                                widget.onSend();
                                if (widget.inputHint == null) {
                                  _focusNode.requestFocus();
                                }
                              }
                            : null,
                      ),
                    if (directActivity)
                      IconButton(
                        key: ValueKey(
                          widget.activityLabel == null
                              ? 'room-dock-games'
                              : 'room-dock-active-activity',
                        ),
                        tooltip: activityLabel,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          foregroundColor: ocean.onContainer,
                        ),
                        icon: Icon(activityIcon, size: 22),
                        onPressed: widget.onOpenGames,
                      ),
                    if (widget.keyboardOpen && !hideKeyboardInTools)
                      const RoomHideKeyboardButton(),
                    if (widget.showStartAction && widget.onStage) startAction,
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
