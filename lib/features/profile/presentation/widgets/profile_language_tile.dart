import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// One language row, with the same language role and action affordance in both
/// preview and signed-in profiles. State and permitted edits belong to callers.
class ProfileLanguageTile extends StatelessWidget {
  const ProfileLanguageTile({
    required this.code,
    this.level,
    this.onManage,
    this.busy = false,
    super.key,
  });

  final String code;
  final String? level;
  final VoidCallback? onManage;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final learning = level != null;
    return Material(
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.large,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(
          Space.md,
          Space.xs,
          Space.sm,
          Space.xs,
        ),
        leading: ExcludeSemantics(
          child: CircleAvatar(
            backgroundColor: learning
                ? context.colors.tertiaryContainer
                : context.colors.primaryContainer,
            foregroundColor: learning
                ? context.colors.onTertiaryContainer
                : context.colors.onPrimaryContainer,
            child: Icon(
              learning ? Icons.translate : Icons.record_voice_over_outlined,
            ),
          ),
        ),
        title: Text(languageLabel(context, code)),
        subtitle: Text(
          learning
              ? '${context.l.learning} · ${levelLabel(context, level!)}'
              : context.l.native,
        ),
        trailing: busy
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : onManage == null
            ? null
            : IconButton(
                tooltip: context.l.manageLanguage,
                icon: const Icon(Icons.chevron_right),
                onPressed: onManage,
              ),
      ),
    );
  }
}
