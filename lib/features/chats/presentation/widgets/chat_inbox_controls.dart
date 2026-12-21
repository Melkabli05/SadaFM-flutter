import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/keyboard_visibility.dart';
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

/// Recipient search shared by the full-screen demo and signed-in sheet.
class ChatRecipientSearch extends StatelessWidget {
  const ChatRecipientSearch({
    required this.controller,
    required this.onChanged,
    this.fieldKey,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final Key? fieldKey;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(SadaRadii.large),
    );
    final compact = SadaLayout.stacksForLargeText(context, at: 16);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        key: fieldKey,
        controller: controller,
        autofocus: autofocus,
        maxLength: 50,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: compact
              ? context.l.peopleSearchShort
              : context.l.peopleSearchPlaceholder,
          semanticCounterText: '',
          counterText: '',
          isDense: true,
          filled: true,
          fillColor: colors.surfaceContainerLow,
          enabledBorder: outline.copyWith(
            borderSide: BorderSide(color: colors.outlineVariant),
          ),
          focusedBorder: outline.copyWith(
            borderSide: BorderSide(color: colors.primary, width: Space.xxs),
          ),
          prefixIcon: const Padding(
            padding: EdgeInsets.all(Space.sm),
            child: SadaAccentIcon(
              icon: Icons.search_rounded,
              accent: SadaAccent.ocean,
              extent: 32,
            ),
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: context.l.clearSearch,
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

/// Keeps the compose FAB above the host shell's navigation insets.
class ChatInboxScaffold extends StatelessWidget {
  const ChatInboxScaffold({
    required this.body,
    this.pickerAppBar,
    this.onCompose,
    super.key,
  });

  final Widget body;
  final PreferredSizeWidget? pickerAppBar;
  final VoidCallback? onCompose;

  @override
  Widget build(BuildContext context) {
    final picker = pickerAppBar != null;
    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Scaffold(
        appBar: pickerAppBar,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: !picker && ChatComposeFab.visible(context)
            ? ChatComposeFab(onPressed: onCompose)
            : null,
        body: picker
            ? body
            : Semantics(
                label: context.l.chats,
                namesRoute: true,
                explicitChildNodes: true,
                child: SafeArea(bottom: false, child: body),
              ),
      ),
    );
  }
}

class ChatComposeFab extends StatelessWidget {
  const ChatComposeFab({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  static bool visible(BuildContext context) =>
      !SadaKeyboardVisibility.visibleOf(context);

  static double scrollClearance(BuildContext context) =>
      visible(context) ? 56 + Space.lg : 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pressShape = SadaShapes.press(
      context,
      rest: SadaShapes.expressiveSurface,
      pressed: SadaShapes.large,
    );
    return FloatingActionButton(
      key: const ValueKey('chat-compose-action'),
      heroTag: null,
      tooltip: context.l.newChat,
      onPressed: onPressed,
      shape: WidgetStateOutlinedBorder.resolveWith(pressShape.resolve),
      clipBehavior: Clip.antiAlias,
      elevation: 3,
      highlightElevation: 1,
      disabledElevation: 0,
      backgroundColor: onPressed == null
          ? colors.surfaceContainerHigh
          : colors.primary,
      foregroundColor: onPressed == null
          ? colors.onSurfaceVariant
          : colors.onPrimary,
      child: const Icon(Icons.edit_rounded),
    );
  }
}
