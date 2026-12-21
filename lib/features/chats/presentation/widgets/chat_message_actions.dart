import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Flat message actions get tactile feedback without an entrance animation.
WidgetStateProperty<Color?> messageActionOverlay(
  Color ink,
) => WidgetStateProperty.resolveWith((states) {
  if (states.contains(WidgetState.pressed)) return ink.withValues(alpha: .14);
  if (states.contains(WidgetState.focused)) return ink.withValues(alpha: .12);
  if (states.contains(WidgetState.hovered)) return ink.withValues(alpha: .08);
  return null;
});

ButtonStyle messageReactionStyle(
  BuildContext context, {
  required bool selected,
}) {
  final colors = context.colors;
  return IconButton.styleFrom(
    animationDuration: SadaMotion.duration(context, SadaMotion.fast),
    minimumSize: const Size.square(Space.xxxxl),
    backgroundColor: selected
        ? colors.primary.withValues(alpha: .18)
        : Colors.transparent,
    side: selected
        ? BorderSide(color: colors.primary.withValues(alpha: .55))
        : BorderSide.none,
  ).copyWith(shape: SadaShapes.press(context));
}

/// Native equivalent of the web message-actions panel: one anchored surface
/// with reactions first and the available message actions below.
class ChatMessageActions<T> extends StatefulWidget {
  const ChatMessageActions({
    required this.controller,
    required this.items,
    required this.onAction,
    this.onReaction,
    this.selectedReaction,
    this.actionColor,
    super.key,
  });

  final MenuController controller;
  final List<({T value, String label, IconData icon})> items;
  final ValueChanged<T> onAction;
  final ValueChanged<String>? onReaction;
  final String? selectedReaction;
  final Color? Function(T value)? actionColor;

  @override
  State<ChatMessageActions<T>> createState() => _ChatMessageActionsState<T>();
}

class _ChatMessageActionsState<T> extends State<ChatMessageActions<T>> {
  final _anchorFocus = FocusNode(debugLabel: 'Chat message actions');

  @override
  void dispose() {
    _anchorFocus.dispose();
    super.dispose();
  }

  static const _emojis = ['👍', '❤️', '😂', '😮', '😢', '🔥', '🙏', '👏', '😊'];

  @override
  Widget build(BuildContext context) => MenuAnchor(
    controller: widget.controller,
    childFocusNode: _anchorFocus,
    consumeOutsideTap: true,
    style: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(context.colors.surfaceContainer),
      shape: const WidgetStatePropertyAll(SadaShapes.large),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(vertical: Space.xs),
      ),
    ),
    builder: (context, menu, _) => IconButton(
      focusNode: _anchorFocus,
      tooltip: context.l.moreActions,
      icon: const Icon(Icons.more_horiz),
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
    ),
    menuChildren: [
      if (widget.onReaction case final react?)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.xs),
          child: SizedBox(
            width: math.min(
              336,
              math.max(0, MediaQuery.sizeOf(context).width - 2 * Space.md),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              primary: false,
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Row(
                children: [
                  for (final emoji in _emojis)
                    IconButton(
                      key: ValueKey('dm-reaction-$emoji'),
                      tooltip: '${context.l.dmReact}: $emoji',
                      isSelected: emoji == widget.selectedReaction,
                      autofocus: emoji == _emojis.first,
                      style: messageReactionStyle(
                        context,
                        selected: emoji == widget.selectedReaction,
                      ),
                      icon: Text(emoji, style: context.text.titleLarge),
                      onPressed: () {
                        widget.controller.close();
                        _anchorFocus.requestFocus();
                        react(emoji);
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      for (final (index, item) in widget.items.indexed)
        _action(context, item, index),
    ],
  );

  Widget _action(
    BuildContext context,
    ({T value, String label, IconData icon}) item,
    int index,
  ) {
    final accent = widget.actionColor?.call(item.value);
    return MenuItemButton(
      autofocus: widget.onReaction == null && index == 0,
      style:
          MenuItemButton.styleFrom(
            foregroundColor: accent,
            iconColor: accent,
          ).copyWith(
            overlayColor: messageActionOverlay(
              accent ?? context.colors.primary,
            ),
          ),
      leadingIcon: ExcludeSemantics(child: Icon(item.icon)),
      onPressed: () => widget.onAction(item.value),
      child: Text(item.label),
    );
  }
}
