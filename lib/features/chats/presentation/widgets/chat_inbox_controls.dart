import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class ChatInboxControls extends StatelessWidget {
  const ChatInboxControls({
    required this.hint,
    this.onSearch,
    this.controller,
    this.filters = const [],
    this.selected = 0,
    this.onSelect,
    super.key,
  });

  final String hint;
  final ValueChanged<String>? onSearch;
  final TextEditingController? controller;
  final List<String> filters;
  final int selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Space.xs,
    children: [
      if (onSearch case final searchHandler?)
        TextField(
          key: const ValueKey('chat-inbox-search'),
          controller: controller,
          onChanged: searchHandler,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: hint,
            suffixIcon: controller == null
                ? null
                : ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller!,
                    builder: (context, value, child) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: context.l.clearSearch,
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              controller!.clear();
                              searchHandler('');
                            },
                          ),
                  ),
            isDense: true,
            constraints: const BoxConstraints(minHeight: 48),
          ),
        ),
      if (filters.isNotEmpty)
        LayoutBuilder(
          builder: (context, constraints) {
            Widget option(int index) => Semantics(
              selected: selected == index,
              child: TextButton(
                key: ValueKey('chat-inbox-tab-$index'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  backgroundColor: selected == index
                      ? context.colors.primaryContainer
                      : Colors.transparent,
                  foregroundColor: selected == index
                      ? context.colors.onPrimaryContainer
                      : context.colors.onSurfaceVariant,
                ),
                onPressed: () => onSelect?.call(index),
                child: Text(filters[index], textAlign: TextAlign.center),
              ),
            );

            final stack =
                SadaLayout.stacksForLargeText(context, at: 14) ||
                constraints.maxWidth < 76 * filters.length;
            return DecoratedBox(
              decoration: ShapeDecoration(
                color: context.colors.surfaceContainer,
                shape: SadaShapes.large,
              ),
              child: stack
                  ? Column(
                      children: [
                        for (var start = 0; start < filters.length; start += 2)
                          Row(
                            children: [
                              for (var column = 0; column < 2; column++)
                                Expanded(
                                  child: start + column < filters.length
                                      ? option(start + column)
                                      : const SizedBox.shrink(),
                                ),
                            ],
                          ),
                      ],
                    )
                  : Row(
                      children: [
                        for (final (i, _) in filters.indexed)
                          Expanded(child: option(i)),
                      ],
                    ),
            );
          },
        ),
    ],
  );
}

class ChatComposeAction extends StatelessWidget {
  const ChatComposeAction({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('chat-compose-action'),
    padding: const EdgeInsetsDirectional.only(end: Space.md),
    child: SadaLayout.stacksForLargeText(context, at: 14)
        ? IconButton.filled(
            tooltip: context.l.newChat,
            onPressed: onPressed,
            icon: const Icon(Icons.edit),
          )
        : FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.edit, size: 20),
            label: Text(context.l.newChat),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
  );
}
