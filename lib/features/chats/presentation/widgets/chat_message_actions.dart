import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Native equivalent of the web message-actions panel: one anchored surface
/// with reactions first and the available message actions below.
class ChatMessageActions<T> extends StatefulWidget {
  const ChatMessageActions({
    required this.controller,
    required this.items,
    required this.onAction,
    this.onReaction,
    this.selectedReaction,
    super.key,
  });

  final MenuController controller;
  final List<({T value, String label, IconData icon})> items;
  final ValueChanged<T> onAction;
  final ValueChanged<String>? onReaction;
  final String? selectedReaction;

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
                      style: IconButton.styleFrom(
                        animationDuration: SadaMotion.duration(
                          context,
                          SadaMotion.fast,
                        ),
                        minimumSize: const Size(48, 48),
                        backgroundColor: emoji == widget.selectedReaction
                            ? context.colors.primaryContainer
                            : Colors.transparent,
                      ).copyWith(shape: SadaShapes.press(context)),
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
        MenuItemButton(
          autofocus: widget.onReaction == null && index == 0,
          leadingIcon: Icon(item.icon),
          onPressed: () => widget.onAction(item.value),
          child: Text(item.label),
        ),
    ],
  );
}
