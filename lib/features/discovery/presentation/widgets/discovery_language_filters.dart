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
              children: [
                ChoiceChip(
                  label: Text(context.l.all),
                  selected: selectedLanguage == null,
                  onSelected: (_) => onSelected(null),
                ),
                for (final code in visibleLanguages) ...[
                  const SizedBox(width: Space.xs),
                  ChoiceChip(
                    label: Text(languageLabel(context, code)),
                    selected: selectedLanguage == code,
                    onSelected: (_) => onSelected(code),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.xs),
        IconButton.filledTonal(
          onPressed: onMore,
          tooltip: context.l.moreLanguages,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(Space.xxxxl),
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
