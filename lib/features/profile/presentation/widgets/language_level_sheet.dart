import 'package:material_ui/material_ui.dart';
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
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    shape: SadaShapes.sheet,
    sheetAnimationStyle: SadaMotion.controlSheet(context),
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (sheet) => SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.md,
          0,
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
                style: sheet.text.titleLarge,
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          for (final level in levels) ...[
            ListTile(
              shape: SadaShapes.large,
              tileColor: sheet.colors.surfaceContainerLow,
              selectedTileColor: sheet.colors.tertiaryContainer,
              selectedColor: sheet.colors.onTertiaryContainer,
              selected: current == level,
              title: Text(levelLabel(sheet, level)),
              trailing: current == level ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(sheet, level),
            ),
            const SizedBox(height: Space.xxs),
          ],
          if (removeValue != null)
            ListTile(
              shape: SadaShapes.large,
              textColor: sheet.colors.error,
              iconColor: sheet.colors.error,
              leading: const Icon(Icons.remove_circle_outline),
              title: Text(sheet.l.removeLanguage),
              onTap: () => Navigator.pop(sheet, removeValue),
            ),
        ],
      ),
    ),
  );
}
