import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class DiscoveryLanguageFilters extends StatelessWidget {
  const DiscoveryLanguageFilters({
    required this.languages,
    required this.selectedLanguage,
    required this.onSelected,
    required this.onMore,
    super.key,
  });

  final List<String> languages;
  final String? selectedLanguage;
  final ValueChanged<String?> onSelected;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final visibleLanguages = [
      if (selectedLanguage != null && !languages.contains(selectedLanguage))
        selectedLanguage!,
      ...languages,
    ];
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: Space.sm,
              children: [
                _LanguageChoice(
                  label: context.l.all,
                  selected: selectedLanguage == null,
                  onSelected: () => onSelected(null),
                ),
                for (final code in visibleLanguages)
                  _LanguageChoice(
                    label: languageLabel(context, code),
                    flagCountryCode: languageFlagCountryCodeFor(code),
                    selected: selectedLanguage == code,
                    onSelected: () => onSelected(code),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.sm),
        IconButton(
          onPressed: onMore,
          tooltip: context.l.moreLanguages,
          constraints: const BoxConstraints(
            minWidth: Space.xxxxl,
            minHeight: Space.xxxxl,
          ),
          icon: const Icon(Icons.translate),
        ),
      ],
    );
  }
}

/// Flutter documents ChoiceChip as the single-select filter chip. Keep the
/// SDK's keyboard focus, checked state, touch target and interaction feedback.
class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.flagCountryCode,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final String? flagCountryCode;

  @override
  Widget build(BuildContext context) {
    final flagCode = flagCountryCode;
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: true,
      // Material 3 Expressive uses distinct selected and unselected shapes.
      shape: selected ? SadaShapes.pill : SadaShapes.small,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      avatar: flagCode == null || selected
          ? null
          : ExcludeSemantics(
              child: Flag.fromString(
                flagCode.toLowerCase(),
                width: 16,
                height: 12,
                fit: BoxFit.fill,
                borderRadius: 2,
              ),
            ),
      chipAnimationStyle: reduceMotion
          ? ChipAnimationStyle(
              enableAnimation: AnimationStyle.noAnimation,
              selectAnimation: AnimationStyle.noAnimation,
              avatarDrawerAnimation: AnimationStyle.noAnimation,
            )
          : null,
    );
  }
}

Future<void> showDiscoveryLanguagePicker(
  BuildContext context, {
  required String? selectedLanguage,
  required ValueChanged<String?> onSelected,
  Iterable<String> preferredLanguages = const [],
}) => showLanguagePicker(
  context,
  selectedLanguage: selectedLanguage,
  onSelected: onSelected,
  preferredLanguages: preferredLanguages,
  allowAll: true,
);
