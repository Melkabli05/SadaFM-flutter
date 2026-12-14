import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomLanguageChoices extends StatelessWidget {
  const RoomLanguageChoices({
    required this.languages,
    required this.selectedLanguage,
    required this.onSelected,
    required this.onMore,
    super.key,
  });

  final List<String> languages;
  final String selectedLanguage;
  final ValueChanged<String> onSelected;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l.roomLanguagePrompt, style: context.text.titleSmall),
      const SizedBox(height: Space.xs),
      Wrap(
        spacing: Space.xs,
        runSpacing: Space.xs,
        children: [
          for (final code in languages)
            ChoiceChip(
              label: Text(languageLabel(context, code)),
              selected: code == selectedLanguage,
              onSelected: (_) => onSelected(code),
            ),
          ActionChip(
            avatar: const Icon(Icons.search, size: 18),
            label: Text(context.l.moreLanguages),
            onPressed: onMore,
          ),
        ],
      ),
    ],
  );
}
