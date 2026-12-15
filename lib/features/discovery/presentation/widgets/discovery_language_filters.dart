import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class DiscoveryLanguageFilters extends StatelessWidget {
  const DiscoveryLanguageFilters({
    required this.languages,
    required this.preferredLanguages,
    required this.selectedLanguage,
    required this.onSelected,
    required this.onMore,
    super.key,
  });

  final List<String> languages;
  final Set<String> preferredLanguages;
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
                  label: Text(context.l.allLanguages),
                  selected: selectedLanguage == null,
                  onSelected: (_) => onSelected(null),
                ),
                for (final code in visibleLanguages) ...[
                  const SizedBox(width: Space.xs),
                  ChoiceChip(
                    label: Text(
                      preferredLanguages.contains(code)
                          ? context.l.forYouLanguage(
                              languageLabel(context, code),
                            )
                          : languageLabel(context, code),
                    ),
                    selected: selectedLanguage == code,
                    onSelected: (_) => onSelected(code),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.xs),
        Tooltip(
          message: context.l.moreLanguages,
          child: FilledButton.tonalIcon(
            onPressed: onMore,
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.primaryContainer,
              foregroundColor: context.colors.onPrimaryContainer,
            ),
            icon: const Icon(Icons.expand_more),
            label: Text(context.l.more),
          ),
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
