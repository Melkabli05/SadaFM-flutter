import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

typedef MessageMenuAction = ({
  String label,
  IconData icon,
  Color? color,
  VoidCallback onTap,
});

/// Quick reactions that both direct messages and room comments support.
/// The feature translates these glyphs to its own wire format.
enum MessageReaction {
  thumbsUp('👍'),
  heart('❤️'),
  laugh('😂'),
  clap('👏'),
  wow('😮'),
  fire('🔥'),
  thanks('🙏');

  const MessageReaction(this.emoji);
  final String emoji;

  String label(BuildContext context) => switch (this) {
    thumbsUp => context.l.reactionThumbsUp,
    heart => context.l.reactionHeart,
    laugh => context.l.reactionLaugh,
    clap => context.l.reactionClap,
    wow => context.l.reactionWow,
    fire => context.l.reactionFire,
    thanks => context.l.reactionThanks,
  };
}

/// The same focused preview, reaction pill and action card for chats and rooms.
/// Features provide only the applicable actions and still own all permissions.
Future<void> showMessageActions({
  required BuildContext context,
  required bool own,
  required Widget preview,
  required String? selectedReaction,
  required ValueChanged<String>? onReact,
  required List<MessageMenuAction> primaryActions,
  required List<MessageMenuAction> secondaryActions,
  Listenable? session,
  bool Function()? sessionIsCurrent,
}) async {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return;
  final navigator = Navigator.of(context);
  final overlayBox = navigator.overlay?.context.findRenderObject();
  final anchor =
      box.localToGlobal(
        Offset.zero,
        ancestor: overlayBox is RenderBox ? overlayBox : null,
      ) &
      box.size;
  final duration = SadaMotion.duration(context, SadaMotion.fast);
  final route = PageRouteBuilder<VoidCallback>(
    opaque: false,
    barrierDismissible: true,
    barrierColor: context.colors.scrim.withValues(alpha: .28),
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, animation, _) => _MessageActions(
      anchor: anchor,
      own: own,
      preview: preview,
      selectedReaction: selectedReaction,
      onReact: onReact,
      primaryActions: primaryActions,
      secondaryActions: secondaryActions,
    ),
    transitionsBuilder: (context, animation, _, child) =>
        duration == Duration.zero
        ? child
        : FadeTransition(
            opacity: animation.drive(
              CurveTween(curve: SadaMotion.effectsCurve),
            ),
            child: child,
          ),
  );
  void closeIfSessionEnds() {
    if (sessionIsCurrent?.call() != false) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive && sessionIsCurrent?.call() == false) {
        navigator.removeRoute(route);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  session?.addListener(closeIfSessionEnds);
  try {
    final action = await navigator.push(route);
    if (action != null &&
        context.mounted &&
        sessionIsCurrent?.call() != false) {
      action();
    }
  } finally {
    session?.removeListener(closeIfSessionEnds);
  }
}

class MessageActionPreview extends StatelessWidget {
  const MessageActionPreview({
    required this.text,
    required this.own,
    this.author,
    super.key,
  });

  final String text;
  final bool own;
  final String? author;

  @override
  Widget build(BuildContext context) => Material(
    color: own
        ? context.colors.primaryContainer
        : context.colors.surfaceContainer,
    shape: SadaShapes.extraLarge,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (author != null) Text(author!, style: context.text.labelLarge),
            Text(
              text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium,
            ),
          ],
        ),
      ),
    ),
  );
}

class _MessageActions extends StatelessWidget {
  const _MessageActions({
    required this.anchor,
    required this.own,
    required this.preview,
    required this.selectedReaction,
    required this.onReact,
    required this.primaryActions,
    required this.secondaryActions,
  });

  final Rect anchor;
  final bool own;
  final Widget preview;
  final String? selectedReaction;
  final ValueChanged<String>? onReact;
  final List<MessageMenuAction> primaryActions, secondaryActions;

  static const _reactionSpace = Space.xxxxl + Space.xs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final safe = MediaQuery.viewPaddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context);
    const inset = SadaMenuAppearance.inset;
    final side = own
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;
    final canReact = onReact != null;
    final hasDivider = primaryActions.isNotEmpty && secondaryActions.isNotEmpty;

    void dismiss([VoidCallback? action]) => Navigator.of(context).pop(action);

    Widget row(MessageMenuAction item, {bool autofocus = false}) =>
        MenuItemButton(
          autofocus: autofocus,
          overflowAxis: Axis.vertical,
          style: SadaMenuAppearance.itemStyle(context, color: item.color),
          onPressed: () => dismiss(item.onTap),
          child: SadaMenuLabel(icon: item.icon, label: item.label),
        );

    return Material(
      type: MaterialType.transparency,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): dismiss},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: dismiss,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              safe.left + inset,
              safe.top + inset,
              safe.right + inset,
              math.max(safe.bottom, keyboard.bottom) + inset,
            ),
            child: CustomSingleChildLayout(
              delegate: _AnchoredPosition(
                anchor.translate(
                  -safe.left - inset,
                  -safe.top - inset - (canReact ? _reactionSpace : 0),
                ),
                alignRight:
                    own != (Directionality.of(context) == TextDirection.rtl),
              ),
              child: SingleChildScrollView(
                key: const ValueKey('message-actions-scroll'),
                primary: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: Space.xs,
                  children: [
                    if (canReact)
                      Align(
                        alignment: side,
                        child: Material(
                          key: const ValueKey('message-reaction-palette'),
                          color: colors.primaryContainer,
                          elevation: SadaMenuAppearance.elevation,
                          shadowColor: SadaMenuAppearance.shadow(context),
                          shape: SadaShapes.pill,
                          clipBehavior: Clip.antiAlias,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            primary: false,
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.xs,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final reaction in MessageReaction.values)
                                  _ReactionButton(
                                    reaction: reaction,
                                    selected:
                                        selectedReaction == reaction.emoji,
                                    onPressed: () =>
                                        dismiss(() => onReact!(reaction.emoji)),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Align(
                      alignment: side,
                      child: IgnorePointer(
                        child: ExcludeSemantics(child: preview),
                      ),
                    ),
                    Align(
                      alignment: side,
                      child: SizedBox(
                        width: SadaMenuAppearance.width(context),
                        child: Material(
                          key: const ValueKey('message-actions-menu'),
                          color: SadaMenuAppearance.surface(context),
                          elevation: SadaMenuAppearance.elevation,
                          shadowColor: SadaMenuAppearance.shadow(context),
                          shape: SadaMenuAppearance.shape,
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: SadaMenuAppearance.verticalPadding,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final (index, item)
                                    in primaryActions.indexed)
                                  row(item, autofocus: !canReact && index == 0),
                                if (hasDivider) SadaMenuAppearance.divider,
                                for (final (index, item)
                                    in secondaryActions.indexed)
                                  row(
                                    item,
                                    autofocus:
                                        !canReact &&
                                        primaryActions.isEmpty &&
                                        index == 0,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnchoredPosition extends SingleChildLayoutDelegate {
  const _AnchoredPosition(this.anchor, {required this.alignRight});

  final Rect anchor;
  final bool alignRight;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().tighten(
        width: math.min(constraints.maxWidth, anchor.width.clamp(340.0, 520.0)),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (alignRight ? anchor.right - childSize.width : anchor.left).clamp(
      0.0,
      math.max(0.0, size.width - childSize.width),
    ),
    anchor.top.clamp(0.0, math.max(0.0, size.height - childSize.height)),
  );

  @override
  bool shouldRelayout(_AnchoredPosition oldDelegate) =>
      anchor != oldDelegate.anchor || alignRight != oldDelegate.alignRight;
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.reaction,
    required this.selected,
    required this.onPressed,
  });

  final MessageReaction reaction;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    key: ValueKey('message-reaction-${reaction.emoji}'),
    tooltip: reaction.label(context),
    isSelected: selected,
    autofocus: reaction == MessageReaction.thumbsUp,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(Space.xxxxl),
      padding: EdgeInsets.zero,
      animationDuration: SadaMotion.duration(context, SadaMotion.fast),
      backgroundColor: selected
          ? context.colors.primary.withValues(alpha: .18)
          : null,
      side: selected
          ? BorderSide(color: context.colors.primary.withValues(alpha: .55))
          : BorderSide.none,
    ).copyWith(shape: SadaShapes.press(context)),
    icon: Text(
      reaction.emoji,
      textScaler: TextScaler.noScaling,
      style: context.text.titleLarge,
    ),
    onPressed: onPressed,
  );
}
