import 'package:material_ui/material_ui.dart';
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
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (context) => _DiscoveryLanguagePicker(
    selectedLanguage: selectedLanguage,
    onSelected: onSelected,
  ),
);

class _DiscoveryLanguagePicker extends StatelessWidget {
  const _DiscoveryLanguagePicker({
    required this.selectedLanguage,
    required this.onSelected,
  });

  final String? selectedLanguage;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .75,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 8),
            child: Text(
              context.l.chooseLanguage,
              style: context.text.headlineSmall,
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                final languages = [...languageCodes]
                  ..sort(
                    (left, right) => languageLabel(
                      context,
                      left,
                    ).compareTo(languageLabel(context, right)),
                  );
                return ListView(
                  children: [
                    _LanguageOption(
                      title: context.l.allLanguages,
                      selected: selectedLanguage == null,
                      onTap: () {
                        onSelected(null);
                        Navigator.pop(context);
                      },
                    ),
                    for (final code in languages)
                      _LanguageOption(
                        title: languageLabel(context, code),
                        selected: selectedLanguage == code,
                        onTap: () {
                          onSelected(code);
                          Navigator.pop(context);
                        },
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    selected: selected,
    leading: Icon(
      selected ? Icons.radio_button_checked : Icons.radio_button_off,
      color: selected
          ? context.colors.primary
          : context.colors.onSurfaceVariant,
    ),
    title: Text(title),
    onTap: onTap,
  );
}
