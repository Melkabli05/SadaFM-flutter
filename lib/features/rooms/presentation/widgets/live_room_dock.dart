import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';

/// Single Ocean-toned capsule dock for mobile live voice rooms (< 768px):
/// - Start: icon-only mic toggle (speakers) or Raise hand / Join stage (listeners)
/// - Middle: lighter inset message field with `GIF` & room reactions (drops to a
///   slim sub-row when the draft wraps on <= 480px screens)
/// - End: one slot that shows **Games** on empty draft and **Send** with text
///   (keeping keyboard focus on direct Send tap)
class LiveRoomDock extends StatefulWidget {
  const LiveRoomDock({
    required this.fieldKey,
    required this.controller,
    required this.onChanged,
    required this.onSend,
    required this.onStage,
    required this.muted,
    required this.handRaised,
    required this.onToggleMic,
    required this.onToggleHand,
    this.canOpenGames = true,
    this.activityLive = false,
    this.onOpenGames,
    this.onOpenReactions,
    this.onOpenGif,
    this.chatMutedReason,
    this.focusNode,
    this.contextBanner,
    this.participationOverride,
    this.showStartAction = true,
    this.handOnly = false,
    super.key,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final bool onStage;
  final bool muted;
  final bool handRaised;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleHand;
  final bool canOpenGames;
  final bool activityLive;
  final VoidCallback? onOpenGames;
  final VoidCallback? onOpenReactions;
  final VoidCallback? onOpenGif;
  final String? chatMutedReason;
  final Widget? contextBanner, participationOverride;
  final bool showStartAction;
  final bool handOnly;

  @override
  State<LiveRoomDock> createState() => _LiveRoomDockState();
}

class _LiveRoomDockState extends State<LiveRoomDock> {
  final _internalFocusNode = FocusNode(debugLabel: 'Live room composer');
  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode;
  bool _focused = false;
  bool _keepToolsBelow = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
    widget.controller.addListener(_onDraftChanged);
  }

  void _onFocusChanged() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _onDraftChanged() {
    if (widget.controller.text.isEmpty && _keepToolsBelow) {
      setState(() => _keepToolsBelow = false);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onDraftChanged);
    _focusNode.removeListener(_onFocusChanged);
    _internalFocusNode.dispose();
    super.dispose();
  }

  bool _wraps(String text, double width, TextStyle? style) {
    if (width > 480 || text.isEmpty) return false;
    if (text.contains('\n')) return true;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout(maxWidth: math.max(48, width - 196));
    final didWrap = painter.didExceedMaxLines;
    painter.dispose();
    return didWrap;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ocean = SadaAccent.ocean.colors(colors);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final veryNarrow = screenWidth <= 384;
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
            final wrapsNow = _wraps(
              value.text,
              screenWidth,
              context.text.bodyMedium,
            );
            if (wrapsNow && !_keepToolsBelow) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && !_keepToolsBelow) {
                  setState(() => _keepToolsBelow = true);
                }
              });
            }
            final toolsBelow = _keepToolsBelow || wrapsNow;

            final inlineTools = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onOpenGif case final openGif?)
                  TextButton(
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
                        color: chatMuted ? colors.onSurfaceVariant : ocean.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (widget.onOpenReactions case final openReactions?)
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
            if (hasText && !chatMuted) {
              endAction = IconButton.filled(
                key: const ValueKey('room-send-comment'),
                tooltip: context.l.roomSendComment,
                style:
                    IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      animationDuration: SadaMotion.duration(
                        context,
                        SadaMotion.fast,
                      ),
                      backgroundColor: ocean.ink,
                      foregroundColor: colors.onPrimary,
                    ).copyWith(
                      shape: SadaShapes.press(context, rest: SadaShapes.large),
                    ),
                icon: const Icon(Icons.arrow_upward_rounded, size: 22),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  widget.onSend();
                  // Keep text field focused on direct Send tap.
                  _focusNode.requestFocus();
                },
              );
            } else if (widget.canOpenGames && widget.onOpenGames != null) {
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
                borderRadius: BorderRadius.circular(toolsBelow ? 22 : 28),
              ),
              padding: const EdgeInsets.all(2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 3,
                children: [
                  if (widget.showStartAction) startAction,
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(
                          toolsBelow ? 20 : 26,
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
                                child: TextField(
                                  key: widget.fieldKey,
                                  controller: widget.controller,
                                  focusNode: _focusNode,
                                  enabled: !chatMuted,
                                  minLines: 1,
                                  maxLines: 3,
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
                                    contentPadding: EdgeInsets.fromLTRB(
                                      Space.md,
                                      12,
                                      toolsBelow ? Space.md : 0,
                                      toolsBelow ? 6 : 12,
                                    ),
                                  ),
                                ),
                              ),
                              if (!toolsBelow) inlineTools,
                            ],
                          ),
                          if (toolsBelow)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: 4,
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
                  AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    switchInCurve: SadaMotion.spatialCurve,
                    child: KeyedSubtree(
                      key: ValueKey(hasText && !chatMuted ? 'send' : 'games'),
                      child: endAction,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
