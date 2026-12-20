import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

typedef ChatOverlayAction = ({
  String label,
  IconData icon,
  Color? color,
  VoidCallback onTap,
});

/// Material 3 Expressive Fast Spatial spring curve (playful overshoot).
const chatFastSpatialCurve = Cubic(0.34, 1.56, 0.64, 1.0);

/// Material 3 Expressive Default Spatial spring curve (gentle settle).
const chatDefaultSpatialCurve = Cubic(0.22, 1.18, 0.36, 1.0);

/// Opens an anchored Material You long-press reaction overlay:
/// - Dimmed translucent scrim
/// - Elevated message bubble preview
/// - Floating emoji reaction pill directly above
/// - Floating rounded action card directly below (with optional divider)
Future<void> showChatReactionOverlay({
  required BuildContext context,
  required Rect bubbleRect,
  required bool own,
  required Widget bubblePreview,
  required List<String> emojis,
  required String? selectedReaction,
  required ValueChanged<String>? onReact,
  required List<ChatOverlayAction> primaryActions,
  required List<ChatOverlayAction> secondaryActions,
}) {
  final reduceMotion = SadaMotion.shouldReduceMotion(context);
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.28),
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 280),
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 160),
      pageBuilder: (routeContext, animation, _) => _ChatReactionOverlay(
        animation: animation,
        bubbleRect: bubbleRect,
        own: own,
        selectedReaction: selectedReaction,
        emojis: emojis,
        bubblePreview: bubblePreview,
        onReact: onReact == null
            ? null
            : (emoji) {
                Navigator.of(routeContext).pop();
                onReact(emoji);
              },
        primaryActions: [
          for (final item in primaryActions)
            (
              label: item.label,
              icon: item.icon,
              color: item.color,
              onTap: () {
                Navigator.of(routeContext).pop();
                item.onTap();
              },
            ),
        ],
        secondaryActions: [
          for (final item in secondaryActions)
            (
              label: item.label,
              icon: item.icon,
              color: item.color,
              onTap: () {
                Navigator.of(routeContext).pop();
                item.onTap();
              },
            ),
        ],
        onDismiss: () => Navigator.of(routeContext).pop(),
      ),
    ),
  );
}

class _ChatReactionOverlay extends StatelessWidget {
  const _ChatReactionOverlay({
    required this.animation,
    required this.bubbleRect,
    required this.own,
    required this.selectedReaction,
    required this.emojis,
    required this.bubblePreview,
    required this.onReact,
    required this.primaryActions,
    required this.secondaryActions,
    required this.onDismiss,
  });

  final Animation<double> animation;
  final Rect bubbleRect;
  final bool own;
  final String? selectedReaction;
  final List<String> emojis;
  final Widget bubblePreview;
  final ValueChanged<String>? onReact;
  final List<ChatOverlayAction> primaryActions;
  final List<ChatOverlayAction> secondaryActions;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surfaceBg = dark
        ? colors.surfaceContainerHigh
        : colors.surfaceContainerLowest;
    const hPad = 16.0;
    const gap = 4.0;
    const pillHeight = 52.0;
    const rowHeight = 46.0;
    final hasDivider = primaryActions.isNotEmpty && secondaryActions.isNotEmpty;
    final menuHeight =
        12.0 +
        (primaryActions.length + secondaryActions.length) * rowHeight +
        (hasDivider ? 11.0 : 0.0);
    final menuWidth = math.min(236.0, screen.width - 2 * hPad);
    final pillMaxWidth = screen.width - 2 * hPad;

    final minTop = safe.top + Space.sm + pillHeight + gap;
    final maxTop =
        screen.height -
        safe.bottom -
        Space.sm -
        menuHeight -
        gap -
        bubbleRect.height;
    final adjustedBubbleTop = bubbleRect.top
        .clamp(minTop, math.max(minTop, maxTop))
        .toDouble();
    final pillTop = adjustedBubbleTop - pillHeight - gap;
    final menuTop = adjustedBubbleTop + bubbleRect.height + gap;

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final pillSpring = CurvedAnimation(
      parent: animation,
      curve: chatFastSpatialCurve,
      reverseCurve: Curves.easeInCubic,
    );
    final menuSpring = CurvedAnimation(
      parent: animation,
      curve: chatDefaultSpatialCurve,
      reverseCurve: Curves.easeInCubic,
    );

    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onDismiss,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: adjustedBubbleTop,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.md),
                child: FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
                    alignment: own
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: bubblePreview,
                  ),
                ),
              ),
            ),
            if (onReact case final react?)
              Positioned(
                top: pillTop,
                left: hPad,
                right: hPad,
                child: Align(
                  alignment: own
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: FadeTransition(
                    opacity: curved,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.78, end: 1)
                          .animate(pillSpring),
                      alignment: own
                          ? Alignment.bottomRight
                          : Alignment.bottomLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: pillMaxWidth,
                          maxHeight: pillHeight,
                        ),
                        child: Material(
                          color: surfaceBg,
                          elevation: 6,
                          shadowColor: colors.shadow.withValues(alpha: 0.2),
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.xs,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final emoji in emojis)
                                  IconButton(
                                    tooltip: '${context.l.dmReact}: $emoji',
                                    isSelected: emoji == selectedReaction,
                                    style: IconButton.styleFrom(
                                      minimumSize: const Size(42, 42),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      backgroundColor: emoji == selectedReaction
                                          ? colors.primaryContainer
                                          : Colors.transparent,
                                    ),
                                    icon: Text(
                                      emoji,
                                      style: const TextStyle(fontSize: 23),
                                    ),
                                    onPressed: () => react(emoji),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: menuTop,
              left: own ? null : hPad,
              right: own ? hPad : null,
              width: menuWidth,
              child: FadeTransition(
                opacity: curved,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.88, end: 1).animate(menuSpring),
                  alignment: own ? Alignment.topRight : Alignment.topLeft,
                  child: Material(
                    color: surfaceBg,
                    elevation: 6,
                    shadowColor: colors.shadow.withValues(alpha: 0.2),
                    shape: SadaShapes.extraLarge,
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in primaryActions)
                            _MenuActionRow(item: item),
                          if (hasDivider)
                            Divider(
                              height: 11,
                              thickness: 1,
                              indent: Space.md,
                              endIndent: Space.md,
                              color: colors.outlineVariant.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          for (final item in secondaryActions)
                            _MenuActionRow(item: item),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuActionRow extends StatelessWidget {
  const _MenuActionRow({required this.item});

  final ChatOverlayAction item;

  @override
  Widget build(BuildContext context) {
    final fg = item.color ?? context.colors.onSurface;
    return InkWell(
      onTap: item.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          child: Row(
            spacing: Space.sm,
            children: [
              Icon(item.icon, size: 20, color: fg),
              Expanded(
                child: Text(
                  item.label,
                  style: context.text.bodyMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
