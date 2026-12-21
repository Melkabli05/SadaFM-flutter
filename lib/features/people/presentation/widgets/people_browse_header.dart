import 'package:flutter/services.dart';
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
      final modes = _PeopleModes(view: view, onSelectView: onSelectView);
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
                  child: SearchBar(
                    key: const ValueKey('people-search'),
                    controller: searchController,
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(
                      context.colors.surfaceContainer,
                    ),
                    hintText: compactSearch
                        ? context.l.peopleSearchShort
                        : context.l.searchPeople,
                    textInputAction: TextInputAction.search,
                    constraints: const BoxConstraints(minHeight: Space.xxxxl),
                    shape: const WidgetStatePropertyAll(SadaShapes.large),
                    padding: const WidgetStatePropertyAll(
                      EdgeInsetsDirectional.fromSTEB(Space.md, 0, Space.xs, 0),
                    ),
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

class _PeopleModes extends StatelessWidget {
  const _PeopleModes({required this.view, required this.onSelectView});

  final String view;
  final ValueChanged<String> onSelectView;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedIndex = view == 'explore' ? 1 : 0;
    final options = [
      (label: context.l.forYou, action: () => onSelectView('for-you')),
      (
        label: context.l.explorePeopleTab,
        action: () => onSelectView('explore'),
      ),
    ];

    Widget item(int index, {required bool stacked}) {
      final selected = index == selectedIndex;
      return Semantics(
        selected: selected,
        child: TextButton(
          key: ValueKey('people-mode-$index'),
          onPressed: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            options[index].action();
          },
          style: TextButton.styleFrom(
            textStyle: context.text.labelLarge?.copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
            foregroundColor: selected
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
            backgroundColor: stacked && selected
                ? colors.primaryContainer
                : Colors.transparent,
            minimumSize: const Size(Space.xxxxl, Space.xxxxl),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.sm,
              vertical: Space.xs,
            ),
            shape: SadaShapes.pill,
          ),
          child: Text(options[index].label, textAlign: TextAlign.center),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, bounds) {
        final available = (bounds.maxWidth - 2 * Space.xxs) / options.length;
        final stacked =
            available < Space.xxxxl ||
            options.any((option) {
              final painter = TextPainter(
                text: TextSpan(
                  text: option.label,
                  style: context.text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout();
              final fits = painter.width + 2 * Space.sm <= available;
              painter.dispose();
              return !fits;
            });
        return Material(
          color: colors.surfaceContainer,
          shape: stacked ? SadaShapes.large : SadaShapes.pill,
          child: Padding(
            padding: const EdgeInsets.all(Space.xxs),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < options.length; index++)
                        item(index, stacked: true),
                    ],
                  )
                : Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedAlign(
                          key: const ValueKey('people-mode-indicator'),
                          alignment: AlignmentDirectional(
                            2 * selectedIndex / (options.length - 1) - 1,
                            0,
                          ),
                          duration: SadaMotion.duration(
                            context,
                            SadaMotion.standard,
                          ),
                          curve: SadaMotion.spatialCurve,
                          child: FractionallySizedBox(
                            widthFactor: 1 / options.length,
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: colors.primaryContainer,
                                shape: SadaShapes.pill,
                              ),
                            ),
                          ),
                        ),
                      ),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var index = 0; index < options.length; index++)
                              Expanded(child: item(index, stacked: false)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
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
    final ink = active ? colors.onPrimaryContainer : colors.onSurfaceVariant;

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        onTap: enabled ? onPressed : null,
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: SadaMotion.duration(context, SadaMotion.fast),
            curve: SadaMotion.effectsCurve,
            decoration: ShapeDecoration(
              color: enabled && active
                  ? colors.primaryContainer
                  : colors.surfaceContainer,
              shape: active ? SadaShapes.large : SadaShapes.pill,
            ),
            child: TextButton(
              key: const ValueKey('people-filter-trigger'),
              style: TextButton.styleFrom(
                foregroundColor: ink,
                padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                minimumSize: const Size.square(Space.xxxxl),
                shape: active ? SadaShapes.large : SadaShapes.pill,
              ),
              onPressed: enabled ? onPressed : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.tune),
                  if (active) ...[
                    const SizedBox(width: Space.xs),
                    Text('$selectedCount'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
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
      labelStyle: TextStyle(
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
      FilterChip(
        label: Text(context.l.all),
        selected: value == null,
        onSelected: (_) => onChanged(null),
      ),
      for (final option in options)
        FilterChip(
          label: Text(option.label),
          selected: value == option.code,
          onSelected: (selected) => onChanged(selected ? option.code : null),
        ),
    ],
  );
}
