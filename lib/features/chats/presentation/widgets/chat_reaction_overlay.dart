import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_message_actions.dart';

typedef ChatOverlayAction = ({
  String label,
  IconData icon,
  Color? color,
  VoidCallback onTap,
});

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
      barrierColor: context.colors.scrim.withValues(alpha: 0.28),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: reduceMotion ? Duration.zero : SadaMotion.fast,
      reverseTransitionDuration: reduceMotion ? Duration.zero : SadaMotion.fast,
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
    final safe = MediaQuery.viewPaddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final colors = context.colors;
    const inset = SadaMenuAppearance.inset;
    const gap = Space.xs;
    const pillHeight = Space.xxxxl + Space.xs;
    const menuPadding = SadaMenuAppearance.verticalPadding;
    final hasDivider = primaryActions.isNotEmpty && secondaryActions.isNotEmpty;
    final menuHeight =
        menuPadding * 2 +
        (primaryActions.length + secondaryActions.length) *
            SadaMenuAppearance.rowHeight +
        (hasDivider ? SadaMenuAppearance.dividerHeight : 0);
    final menuWidth = SadaMenuAppearance.width(context);
    final top = math.min(screen.height, safe.top + inset);
    final bottom = math.max(
      top,
      screen.height - math.max(safe.bottom, keyboard) - inset,
    );
    final hasReactions = onReact != null && emojis.isNotEmpty;
    final reactionSpace = hasReactions ? pillHeight + gap : 0.0;
    final side = own
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final fade = animation.drive(CurveTween(curve: SadaMotion.effectsCurve));

    Widget appear(Widget child) =>
        reduceMotion ? child : FadeTransition(opacity: fade, child: child);

    final preview = ExcludeSemantics(child: bubblePreview);
    final reactions = hasReactions
        ? Material(
            key: const ValueKey('demo-message-reaction-palette'),
            color: colors.primaryContainer,
            elevation: 3,
            shadowColor: colors.shadow.withValues(alpha: 0.18),
            shape: SadaShapes.pill,
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              primary: false,
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (index, emoji) in emojis.indexed)
                    IconButton(
                      key: ValueKey('demo-message-reaction-$emoji'),
                      autofocus: index == 0,
                      tooltip: '${context.l.dmReact}: $emoji',
                      isSelected: emoji == selectedReaction,
                      style:
                          messageReactionStyle(
                            context,
                            selected: emoji == selectedReaction,
                          ).copyWith(
                            maximumSize: const WidgetStatePropertyAll(
                              Size.square(Space.xxxxl),
                            ),
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.zero,
                            ),
                          ),
                      icon: Text(emoji, style: context.text.titleLarge),
                      onPressed: () => onReact!(emoji),
                    ),
                ],
              ),
            ),
          )
        : null;

    final menu = SizedBox(
      width: menuWidth,
      child: Material(
        key: const ValueKey('demo-message-actions-menu'),
        color: SadaMenuAppearance.surface(context),
        elevation: SadaMenuAppearance.elevation,
        shadowColor: SadaMenuAppearance.shadow(context),
        shape: SadaMenuAppearance.shape,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: menuPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in primaryActions) _MenuActionRow(item: item),
              if (hasDivider) SadaMenuAppearance.divider,
              for (final item in secondaryActions) _MenuActionRow(item: item),
            ],
          ),
        ),
      ),
    );

    final needScroll =
        SadaLayout.stacksForLargeText(context, at: 14) ||
        reactionSpace + bubbleRect.height + gap + menuHeight > bottom - top;
    final bubbleTop = bubbleRect.top
        .clamp(
          top + reactionSpace,
          math.max(
            top + reactionSpace,
            bottom - bubbleRect.height - gap - menuHeight,
          ),
        )
        .toDouble();
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onDismiss,
        excludeFromSemantics: true,
        child: Stack(
          children: [
            if (needScroll)
              Positioned(
                top: top,
                bottom: screen.height - bottom,
                left: inset,
                right: inset,
                child: appear(
                  SingleChildScrollView(
                    key: const ValueKey('demo-message-actions-scroll'),
                    primary: false,
                    child: Column(
                      spacing: gap,
                      children: [
                        if (reactions != null)
                          Align(alignment: side, child: reactions),
                        preview,
                        Align(alignment: side, child: menu),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
              if (reactions != null)
                Positioned(
                  top: bubbleTop - reactionSpace,
                  left: inset,
                  right: inset,
                  height: pillHeight,
                  child: Align(alignment: side, child: appear(reactions)),
                ),
              Positioned(
                left: inset,
                right: inset,
                top: bubbleTop,
                child: preview,
              ),
              Positioned(
                top: bubbleTop + bubbleRect.height + gap,
                left: inset,
                right: inset,
                child: Align(alignment: side, child: appear(menu)),
              ),
            ],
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
      overlayColor: messageActionOverlay(item.color ?? context.colors.primary),
      borderRadius: BorderRadius.circular(SadaRadii.small),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: SadaMenuAppearance.rowHeight,
        ),
        child: Padding(
          padding: SadaMenuAppearance.rowPadding,
          child: SadaMenuLabel(icon: item.icon, label: item.label, color: fg),
        ),
      ),
    );
  }
}
