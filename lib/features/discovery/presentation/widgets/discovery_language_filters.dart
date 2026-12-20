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
                SadaExpressiveFilterChip(
                  label: context.l.all,
                  selected: selectedLanguage == null,
                  onTap: () => onSelected(null),
                ),
                for (final code in visibleLanguages)
                  SadaExpressiveFilterChip(
                    label: languageLabel(context, code),
                    flagCountryCode: languageFlagCountryCodeFor(code),
                    selected: selectedLanguage == code,
                    onTap: () => onSelected(code),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.sm),
        IconButton.filledTonal(
          onPressed: onMore,
          tooltip: context.l.moreLanguages,
          style: context.tonalActionStyle,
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
