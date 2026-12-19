import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// Selection only; the caller owns local drafts or server mutations.
Future<String?> showLanguageLevelSheet(
  BuildContext context, {
  required String language,
  required String current,
  required List<String> levels,
  String? removeValue,
}) {
  FocusScope.of(context).unfocus();
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Semantics(
              header: true,
              child: Text(
                '${languageLabel(sheet, language)} · ${sheet.l.languageLevel}',
                style: sheet.text.titleLarge,
              ),
            ),
          ),
          for (final level in levels)
            ListTile(
              selected: current == level,
              title: Text(levelLabel(sheet, level)),
              trailing: current == level ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(sheet, level),
            ),
          if (removeValue != null) ...[
            const Divider(),
            ListTile(
              leading: Icon(
                Icons.remove_circle_outline,
                color: sheet.colors.error,
              ),
              title: Text(sheet.l.removeLanguage),
              onTap: () => Navigator.pop(sheet, removeValue),
            ),
          ],
        ],
      ),
    ),
  );
}
