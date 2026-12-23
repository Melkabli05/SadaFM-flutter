import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoButton,
        CupertinoSlidingSegmentedControl,
        CupertinoTextField,
        OverlayVisibilityMode;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sadafm_mobile/design_system/text_selection_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';

/// The native equivalent of the web People header. The caller owns all state.
class PeopleBrowseHeader extends StatelessWidget {
  const PeopleBrowseHeader({
    required this.view,
    required this.searchController,
    required this.spokenOptions,
    required this.learningOptions,
    required this.spokenLanguage,
    required this.learningLanguage,
    required this.onSearch,
    required this.onClearSearch,
    this.onSearchAll,
    this.modeTrailing,
    required this.onSelectView,
    required this.onOpenFilters,
    required this.onSelectSpokenLanguage,
    required this.onRemoveSpokenFilter,
    required this.onRemoveLearningFilter,
    super.key,
  });

  final String view;
  final TextEditingController searchController;
  final List<LanguageOption> spokenOptions, learningOptions;
  final String? spokenLanguage, learningLanguage;
  final ValueChanged<String> onSearch, onSelectView;
  final VoidCallback onClearSearch, onOpenFilters;
  final VoidCallback? onSearchAll;
  final Widget Function(bool browsing)? modeTrailing;
  final ValueChanged<String?> onSelectSpokenLanguage;
  final VoidCallback onRemoveSpokenFilter, onRemoveLearningFilter;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: searchController,
    builder: (context, _) {
      final browsing = searchController.text.trim().isEmpty;
      final apple = !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS;

      final compactSearch = SadaLayout.stacksForLargeText(context, at: 16);
      final filterCount =
          (spokenLanguage == null ? 0 : 1) + (learningLanguage == null ? 0 : 1);
      final quickOptions = spokenOptions.take(3).toList();
      final showQuick =
          browsing && view == 'for-you' && quickOptions.isNotEmpty;
      final showAppliedSpoken =
          spokenLanguage != null &&
          (!showQuick ||
              !quickOptions.any((option) => option.code == spokenLanguage));
      void selectMode(String selected) {
        if (selected == 'for-you' && selected != view) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
        onSelectView(selected);
      }

      final modes = LayoutBuilder(
        builder: (context, bounds) {
          final labels = [context.l.forYou, context.l.explorePeopleTab];
          final textStyle = context.text.labelLarge;
          final available = bounds.maxWidth / 2 - Space.xxxxl;
          final vertical =
              available <= 0 ||
              SadaLayout.stacksForLargeText(context, at: 14) ||
              labels.any((label) {
                final painter = TextPainter(
                  text: TextSpan(text: label, style: textStyle),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout();
                final fits = painter.width <= available;
                painter.dispose();
                return !fits;
              });
          // The installed Cupertino control has its own spring. For reduced
          // motion and labels that cannot fit, use the static accessible
          // Material selection fallback, without a second selection state.
          if (apple && !vertical && !SadaMotion.shouldReduceMotion(context)) {
            return CupertinoSlidingSegmentedControl<String>(
              key: const ValueKey('people-mode-ios'),
              groupValue: view,
              backgroundColor: context.colors.surfaceContainerHigh,
              thumbColor: context.colors.primaryContainer,
              onValueChanged: (value) {
                if (value != null) selectMode(value);
              },
              children: {
                for (final (index, label) in labels.indexed)
                  (index == 0 ? 'for-you' : 'explore'): ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                      child: Text(
                        label,
                        key: ValueKey('people-mode-$index'),
                        style: context.text.labelLarge?.copyWith(
                          color: view == (index == 0 ? 'for-you' : 'explore')
                              ? context.colors.onPrimaryContainer
                              : context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              },
            );
          }
          return SegmentedButton<String>(
            // material_ui 1.14 doesn't update the render object's expanded
            // flag on direction changes. Recreate only this stateless control.
            key: ValueKey(
              vertical ? 'people-mode-vertical' : 'people-mode-horizontal',
            ),
            segments: [
              for (final (index, label) in labels.indexed)
                ButtonSegment(
                  value: index == 0 ? 'for-you' : 'explore',
                  label: Text(label, key: ValueKey('people-mode-$index')),
                ),
            ],
            selected: {view},
            direction: vertical ? Axis.vertical : Axis.horizontal,
            expandedInsets: vertical ? null : EdgeInsets.zero,
            style: SadaMotion.shouldReduceMotion(context)
                ? const ButtonStyle(animationDuration: Duration.zero)
                : null,
            onSelectionChanged: (selection) => selectMode(selection.single),
          );
        },
      );
      final trailing = modeTrailing?.call(browsing);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (trailing == null)
            modes
          else
            Row(
              spacing: Space.xs,
              children: [
                Expanded(child: modes),
                trailing,
              ],
            ),
          const SizedBox(height: Space.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Semantics(
                  label: compactSearch ? context.l.searchPeople : null,
                  hint: context.l.peopleSearchPlaceholder,
                  // SearchBar handles its own visual height; the normal form
                  // field's inherited 48dp minimum otherwise displaces its text.
                  child: apple
                      ? _ApplePeopleSearch(
                          controller: searchController,
                          hint: compactSearch
                              ? context.l.peopleSearchShort
                              : context.l.searchPeople,
                          onChanged: onSearch,
                          onClear: onClearSearch,
                        )
                      : InputDecorationTheme(
                          filled: false,
                          constraints: const BoxConstraints(),
                          child: SearchBar(
                            key: const ValueKey('people-search'),
                            controller: searchController,
                            hintText: compactSearch
                                ? context.l.peopleSearchShort
                                : context.l.searchPeople,
                            textInputAction: TextInputAction.search,
                            side: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.focused)
                                  ? BorderSide(
                                      color: context.colors.primary,
                                      width: Space.xxs,
                                    )
                                  : BorderSide.none,
                            ),
                            smartDashesType: SmartDashesType.disabled,
                            smartQuotesType: SmartQuotesType.disabled,
                            leading: const Icon(Icons.search),
                            trailing: [
                              if (searchController.text.isNotEmpty)
                                IconButton(
                                  tooltip: context.l.clearSearch,
                                  onPressed: onClearSearch,
                                  icon: const Icon(Icons.clear),
                                ),
                            ],
                            onChanged: onSearch,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: Space.sm),
              _FilterButton(
                selectedCount: filterCount,
                enabled:
                    filterCount > 0 ||
                    spokenOptions.isNotEmpty ||
                    learningOptions.isNotEmpty,
                onPressed: onOpenFilters,
              ),
            ],
          ),
          if (showAppliedSpoken || learningLanguage != null) ...[
            const SizedBox(height: Space.xs),
            Wrap(
              spacing: Space.sm,
              children: [
                if (showAppliedSpoken)
                  _AppliedLanguage(
                    options: spokenOptions,
                    code: spokenLanguage!,
                    spoken: true,
                    onRemove: onRemoveSpokenFilter,
                  ),
                if (learningLanguage case final code?)
                  _AppliedLanguage(
                    options: learningOptions,
                    code: code,
                    spoken: false,
                    onRemove: onRemoveLearningFilter,
                  ),
                if (!browsing && onSearchAll != null)
                  TextButton(
                    onPressed: onSearchAll,
                    child: Text(context.l.peopleSearchAll),
                  ),
              ],
            ),
          ],
          if (showQuick) ...[
            const SizedBox(height: Space.sm),
            _QuickLanguageFilters(
              options: quickOptions,
              value: spokenLanguage,
              onChanged: onSelectSpokenLanguage,
            ),
          ],
        ],
      );
    },
  );
}

/// Native Cupertino text entry with the bundled icon font and a full-size
/// accessible Clear action. No unbundled CupertinoIcons glyphs.
class _ApplePeopleSearch extends StatelessWidget {
  const _ApplePeopleSearch({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: CupertinoTextField(
        key: const ValueKey('people-search'),
        controller: controller,
        placeholder: hint,
        style: context.text.bodyLarge,
        placeholderStyle: context.text.bodyLarge?.copyWith(
          color: colors.onSurfaceVariant,
        ),
        prefix: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: Space.sm,
            end: Space.xs,
          ),
          child: ExcludeSemantics(
            child: Icon(Icons.search, color: colors.onSurfaceVariant),
          ),
        ),
        suffix: controller.text.isNotEmpty
            ? Tooltip(
                message: context.l.clearSearch,
                child: CupertinoButton(
                  minimumSize: const Size.square(48),
                  padding: EdgeInsets.zero,
                  onPressed: onClear,
                  child: Icon(Icons.clear, color: colors.onSurfaceVariant),
                ),
              )
            : null,
        // Always show a clear button for a nonempty value, including editing.
        suffixMode: OverlayVisibilityMode.always,
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.xs,
          Space.sm,
          Space.sm,
          Space.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(SadaRadii.medium),
        ),
        textInputAction: TextInputAction.search,
        autocorrect: false,
        smartQuotesType: SmartQuotesType.disabled,
        smartDashesType: SmartDashesType.disabled,
        onChanged: onChanged,
        contextMenuBuilder: sadaTextSelectionMenu,
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.selectedCount,
    required this.enabled,
    required this.onPressed,
  });

  final int selectedCount;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = selectedCount > 0;
    final label = active
        ? context.l.peopleFilterCount(selectedCount)
        : context.l.peopleFilters;
    final icon = ExcludeSemantics(
      child: active
          ? Badge.count(
              count: selectedCount,
              backgroundColor: colors.primary,
              textColor: colors.onPrimary,
              child: const Icon(Icons.tune),
            )
          : const Icon(Icons.tune),
    );
    if (!kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
      return Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: CupertinoButton(
          key: const ValueKey('people-filter-trigger'),
          minimumSize: const Size.square(48),
          padding: EdgeInsets.zero,
          color: active ? colors.primaryContainer : null,
          borderRadius: BorderRadius.circular(SadaRadii.medium),
          onPressed: enabled ? onPressed : null,
          child: Semantics(
            label: label,
            excludeSemantics: true,
            child: IconTheme(
              data: IconThemeData(
                color: active
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
                size: 24,
              ),
              child: icon,
            ),
          ),
        ),
      );
    }
    // This opens a filter editor, it is not itself a toggle.
    return active
        ? IconButton.filledTonal(
            key: const ValueKey('people-filter-trigger'),
            tooltip: label,
            style: context.tonalActionStyle,
            onPressed: enabled ? onPressed : null,
            icon: icon,
          )
        : IconButton(
            key: const ValueKey('people-filter-trigger'),
            tooltip: label,
            onPressed: enabled ? onPressed : null,
            icon: icon,
          );
  }
}

class _AppliedLanguage extends StatelessWidget {
  const _AppliedLanguage({
    required this.options,
    required this.code,
    required this.spoken,
    required this.onRemove,
  });

  final List<LanguageOption> options;
  final String code;
  final bool spoken;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final name =
        options.where((option) => option.code == code).firstOrNull?.label ??
        code;
    final colors = context.colors;
    return InputChip(
      key: ValueKey(
        spoken ? 'people-applied-spoken' : 'people-applied-learning',
      ),
      deleteIcon: const Icon(Icons.close),
      label: Text(
        spoken
            ? context.l.peopleSpeaksLabel(name)
            : context.l.peopleLearningLabel(name),
      ),
      deleteButtonTooltipMessage: spoken
          ? context.l.removePeopleSpokenFilter(name)
          : context.l.removePeopleLearningFilter(name),
      onDeleted: onRemove,
      backgroundColor: spoken
          ? colors.primaryContainer
          : colors.tertiaryContainer,
      labelStyle: context.text.labelLarge?.copyWith(
        color: spoken ? colors.onPrimaryContainer : colors.onTertiaryContainer,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      side: BorderSide.none,
    );
  }
}

class _QuickLanguageFilters extends StatelessWidget {
  const _QuickLanguageFilters({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<LanguageOption> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => SadaFilterRow(
    children: [
      peopleLanguageChoice(
        context,
        label: context.l.all,
        selected: value == null,
        onSelected: (_) => onChanged(null),
      ),
      for (final option in options)
        peopleLanguageChoice(
          context,
          label: option.label,
          selected: value == option.code,
          onSelected: (selected) => onChanged(selected ? option.code : null),
        ),
    ],
  );
}
