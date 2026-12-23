import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/content_sheet.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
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
  return showSadaContentSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: SadaShapes.sheet,
    builder: (sheet) => SafeArea(
      top: false,
      child: RadioGroup<String>(
        groupValue: current,
        onChanged: (value) {
          if (value != null) Navigator.pop(sheet, value);
        },
        child: ListView(
          controller: sadaSheetScrollController(sheet),
          shrinkWrap: true,
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.md,
            Space.xs,
            Space.md,
            Space.md,
          ),
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.xs),
              leading: const SadaAccentIcon(
                icon: Icons.translate_outlined,
                accent: SadaAccent.lavender,
                shape: SadaShapes.expressiveSurface,
              ),
              title: Semantics(
                header: true,
                child: Text(
                  '${languageLabel(sheet, language)} · ${sheet.l.languageLevel}',
                  style: sheet.text.sheetTitle,
                ),
              ),
            ),
            const SizedBox(height: Space.xs),
            for (final (index, level) in levels.indexed) ...[
              RadioListTile<String>.adaptive(
                key: ValueKey('profile-language-choice-$level'),
                value: level,
                shape: levels.length == 1
                    ? SadaShapes.large
                    : index == 0
                    ? SadaShapes.connectedTop
                    : index == levels.length - 1
                    ? SadaShapes.connectedBottom
                    : SadaShapes.small,
                minTileHeight: 56,
                tileColor: sheet.colors.surfaceContainerLow,
                selectedTileColor: sheet.colors.tertiaryContainer,
                activeColor: sheet.colors.tertiary,
                selected: current == level,
                useCupertinoCheckmarkStyle: true,
                title: Text(
                  levelLabel(sheet, level),
                  style: sheet.text.bodyLarge?.copyWith(
                    color: current == level
                        ? sheet.colors.onTertiaryContainer
                        : sheet.colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: Space.xxs),
            ],
            if (removeValue != null) ...[
              const SizedBox(height: Space.sm),
              ListTile(
                minTileHeight: 48,
                shape: SadaShapes.large,
                textColor: sheet.colors.error,
                iconColor: sheet.colors.error,
                leading: const Icon(Icons.remove_circle_outline),
                title: Text(sheet.l.removeLanguage),
                onTap: () => Navigator.pop(sheet, removeValue),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
