import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';

/// Single Ocean-toned capsule dock for mobile live voice rooms (< 768px):
/// - Listeners use the leading participation action; speakers mute on the right.
/// - Middle: lighter inset message field with tools that fit the available width
/// - End: one slot that shows **Games** on empty draft and **Send** with text
///   (keeping keyboard focus on direct Send tap)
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
    this.onOpenReactions,
    this.onOpenGif,
    this.mentionAction,
    this.chatMutedReason,
    this.focusNode,
    this.contextBanner,
    this.participationOverride,
    this.showStartAction = true,
    this.handOnly = false,
    this.keyboardOpen = false,
    super.key,
  });

  final Key fieldKey;
  final RoomMentionController controller;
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
  final VoidCallback? onOpenReactions;
  final VoidCallback? onOpenGif;
  final String? chatMutedReason;
  final Widget? contextBanner, participationOverride, mentionAction;
  final bool showStartAction;
  final bool handOnly, keyboardOpen;

  @override
  State<LiveRoomDock> createState() => _LiveRoomDockState();
}

class _LiveRoomDockState extends State<LiveRoomDock> {
  final _internalFocusNode = FocusNode(debugLabel: 'Live room composer');
  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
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
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final chatMuted = widget.chatMutedReason != null;

    final Widget startAction;
    if (widget.participationOverride case final control?) {
      startAction = control;
    } else if (widget.onStage) {
      final isLive = !widget.muted;
      startAction = Semantics(
        button: true,
        toggled: isLive,
        label: isLive ? context.l.mute : context.l.unmute,
        child: IconButton(
          key: const ValueKey('room-dock-mic'),
          tooltip: isLive ? context.l.mute : context.l.unmute,
          onPressed: () {
            HapticFeedback.selectionClick();
            widget.onToggleMic();
          },
          icon: Icon(isLive ? Icons.mic : Icons.mic_off_outlined, size: 22),
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: const CircleBorder(),
            backgroundColor: isLive
                ? ocean.ink
                : colors.surfaceContainerHighest,
            foregroundColor: isLive
                ? colors.onPrimary
                : colors.onSurfaceVariant,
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
      if (veryNarrow || widget.handOnly) {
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
            minimumSize: const Size(48, 48),
            shape: const CircleBorder(),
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
            final sendAvailable = hasText && !chatMuted;
            final endSlot = sendAvailable || widget.onOpenGames != null;
            final choosingMention =
                _focused && widget.controller.activeMention != null;
            final openGif = choosingMention ? null : widget.onOpenGif;
            final openReactions = choosingMention
                ? null
                : widget.onOpenReactions;
            final toolCount =
                (openGif == null ? 0 : 1) +
                (widget.mentionAction == null ? 0 : 1) +
                (openReactions == null ? 0 : 1);
            final minimumEditor =
                MediaQuery.textScalerOf(context).scale(14) * 8;
            final toolsBelow =
                toolCount > 0 &&
                availableWidth <
                    minimumEditor +
                        48 * toolCount +
                        (widget.keyboardOpen ? 164 : 116) -
                        (endSlot ? 0 : 48) +
                        (widget.onReturnToAudience == null ? 0 : Space.xxxxl);

            final inlineTools = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?widget.mentionAction,
                if (openGif != null)
                  Tooltip(
                    message: context.l.openGifs,
                    child: TextButton(
                      onPressed: chatMuted ? null : openGif,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: ocean.ink,
                      ),
                      child: Text(
                        context.l.gif,
                        style: context.text.labelLarge?.copyWith(
                          color: chatMuted
                              ? colors.onSurfaceVariant
                              : ocean.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (openReactions != null)
                  IconButton(
                    tooltip: context.l.reactToRoom,
                    onPressed: openReactions,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: colors.onSurfaceVariant,
                    ),
                    icon: const Icon(
                      Icons.sentiment_satisfied_alt_outlined,
                      size: 22,
                    ),
                  ),
              ],
            );

            final Widget endAction;
            if (sendAvailable) {
              endAction = RoomCommentSendButton(
                onSend: () {
                  widget.onSend();
                  _focusNode.requestFocus();
                },
              );
            } else if (widget.onOpenGames != null) {
              endAction = IconButton(
                key: const ValueKey('room-dock-games'),
                tooltip: context.l.activities,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  shape: const CircleBorder(),
                  foregroundColor: ocean.onContainer,
                ),
                icon: const Icon(Icons.sports_esports, size: 22),
                onPressed: widget.onOpenGames,
              );
            } else {
              endAction = const SizedBox.shrink();
            }

            return Container(
              key: const ValueKey('live-room-dock'),
              decoration: BoxDecoration(
                color: ocean.container,
                borderRadius: BorderRadius.circular(
                  toolsBelow ? SadaRadii.surface : SadaRadii.extraLarge,
                ),
              ),
              padding: const EdgeInsets.all(2),
              child: Row(
                // Anchor the two seat actions on opposite physical edges.
                // Child text and the composer's accessories keep their locale.
                textDirection: widget.onStage ? TextDirection.ltr : null,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 3,
                children: [
                  if (widget.showStartAction && !widget.onStage) startAction,
                  if (widget.onReturnToAudience case final onReturn?)
                    RoomReturnToAudienceButton(onPressed: onReturn),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(
                          toolsBelow ? SadaRadii.textField : SadaRadii.surface,
                        ),
                        border: Border.all(
                          color: _focused || hasText
                              ? ocean.ink
                              : ocean.container,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: RoomCommentShortcuts(
                                  controller: widget.controller,
                                  compact: widget.keyboardOpen,
                                  onSend: chatMuted ? null : widget.onSend,
                                  child: TextField(
                                    key: widget.fieldKey,
                                    controller: widget.controller,
                                    focusNode: _focusNode,
                                    enabled: !chatMuted,
                                    minLines: 1,
                                    maxLines: widget.keyboardOpen ? 2 : 3,
                                    maxLength: roomCommentLimit,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    textInputAction: TextInputAction.newline,
                                    onChanged: widget.onChanged,
                                    decoration: InputDecoration(
                                      hintText: chatMuted
                                          ? widget.chatMutedReason
                                          : context.l.roomWriteComment,
                                      hintMaxLines: 1,
                                      counterText: '',
                                      isDense: true,
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                      ),
                                      contentPadding:
                                          EdgeInsetsDirectional.fromSTEB(
                                            Space.md,
                                            12,
                                            toolsBelow ? Space.md : 0,
                                            toolsBelow ? 6 : 12,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                              if (!toolsBelow) inlineTools,
                            ],
                          ),
                          if (toolsBelow)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                end: 4,
                                bottom: 2,
                              ),
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: inlineTools,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (endSlot)
                    AnimatedSwitcher(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      switchInCurve: SadaMotion.spatialCurve,
                      child: KeyedSubtree(
                        key: ValueKey(sendAvailable ? 'send' : 'games'),
                        child: endAction,
                      ),
                    ),
                  if (widget.keyboardOpen) const RoomHideKeyboardButton(),
                  if (widget.showStartAction && widget.onStage) startAction,
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
