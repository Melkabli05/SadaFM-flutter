import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// Learning languages sit side by side only when their labels have room.
class ProfileLearningTiles extends StatelessWidget {
  const ProfileLearningTiles({
    required this.tiles,
    this.ownerLayout = false,
    super.key,
  });

  final List<Widget> tiles;
  final bool ownerLayout;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final paired =
          tiles.length > 1 &&
          bounds.maxWidth >= (ownerLayout ? 480 : 440) &&
          !SadaLayout.stacksForLargeText(context, at: 14);
      final width = paired ? (bounds.maxWidth - Space.sm) / 2 : bounds.maxWidth;
      return Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          for (final tile in tiles) SizedBox(width: width, child: tile),
        ],
      );
    },
  );
}

/// Compact role and proficiency tile used by both preview and signed-in profiles.
class ProfileLanguageTile extends StatelessWidget {
  const ProfileLanguageTile({
    required this.code,
    this.level,
    this.onManage,
    this.busy = false,
    this.paired = false,
    this.ownerLayout = false,
    this.showManageAffordance = false,
    super.key,
  });

  final String code;
  final String? level;
  final VoidCallback? onManage;
  final bool busy, paired, ownerLayout, showManageAffordance;

  @override
  Widget build(BuildContext context) {
    final level = this.level;
    final learning = level != null;
    final accent = learning ? SadaAccent.lavender : SadaAccent.ocean;
    final tone = accent.colors(context.colors);
    final nativeName = languageNativeLabel(code);
    final codePoint = baseLanguageCode(code);
    final mark = switch (codePoint) {
      'ar' => 'ع',
      '' => '–',
      _ when languageOption(code)?.rtl == true && nativeName.isNotEmpty =>
        nativeName.characters.first,
      _ => codePoint[0].toUpperCase() + codePoint.substring(1),
    };
    final label = learning ? levelLabel(context, level) : context.l.native;
    final largeText = SadaLayout.stacksForLargeText(context, at: 14);
    final markSize = largeText ? Space.xxxxl : Space.xxxl;
    if (!ownerLayout) {
      return Card.filled(
        color: tone.container,
        shape: paired
            ? (learning ? SadaShapes.connectedBottom : SadaShapes.connectedTop)
            : SadaShapes.large,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          titleAlignment: ListTileTitleAlignment.center,
          leading: ExcludeSemantics(
            child: CircleAvatar(
              backgroundColor: context.colors.surfaceContainerLowest,
              foregroundColor: tone.ink,
              child: Text(mark, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          title: Text(
            languageLabel(context, code),
            style: context.text.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: tone.onContainer,
            ),
          ),
          subtitle: Wrap(
            spacing: Space.xs,
            runSpacing: Space.xxs,
            children: [
              Text(
                learning ? context.l.theyAreLearning : context.l.theySpeak,
                style: context.text.bodySmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
              if (learning) const ExcludeSemantics(child: Text('·')),
              if (learning)
                Text(
                  label,
                  style: context.text.bodySmall?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
            ],
          ),
        ),
      );
    }
    final identity = Row(
      children: [
        ExcludeSemantics(
          child: Container(
            constraints: BoxConstraints(minHeight: markSize),
            alignment: AlignmentDirectional.center,
            padding: const EdgeInsets.all(Space.xs),
            width: markSize,
            decoration: ShapeDecoration(
              color: context.colors.surfaceContainerLowest,
              shape: learning
                  ? SadaShapes.expressiveSurface
                  : const CircleBorder(),
            ),
            child: Text(
              mark,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall?.copyWith(color: tone.onContainer),
            ),
          ),
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                learning
                    ? context.l.profileImLearning
                    : context.l.profileISpeak,
                style: context.text.bodySmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
              Text(
                languageLabel(context, code),
                style: context.text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tone.onContainer,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final proficiency = busy
        ? SizedBox.square(
            dimension: Space.lg,
            child: SadaLoadingIndicator(strokeWidth: 2, color: tone.ink),
          )
        : Wrap(
            spacing: Space.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.end,
            children: [
              if (learning)
                _ProficiencyBars(level: level, ink: tone.onContainer),
              Text(
                label,
                style: context.text.labelLarge?.copyWith(
                  color: tone.onContainer,
                ),
              ),
              if (showManageAffordance && onManage != null)
                ExcludeSemantics(
                  child: Icon(
                    Icons.expand_more,
                    size: Space.md,
                    color: tone.onContainer,
                  ),
                ),
            ],
          );
    final tile = Material(
      color: tone.container,
      shape: paired
          ? (learning ? SadaShapes.connectedBottom : SadaShapes.connectedTop)
          : SadaShapes.expressiveSurface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onManage,
        child: Padding(
          padding: const EdgeInsets.all(Space.sm),
          child: LayoutBuilder(
            builder: (context, bounds) =>
                largeText || bounds.maxWidth < (learning ? 320 : 248)
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      identity,
                      const SizedBox(height: Space.xs),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: proficiency,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: identity),
                      const SizedBox(width: Space.sm),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: bounds.maxWidth * .44,
                        ),
                        child: proficiency,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
    return onManage == null
        ? tile
        : Tooltip(message: context.l.manageLanguage, child: tile);
  }
}

class _ProficiencyBars extends StatelessWidget {
  const _ProficiencyBars({required this.level, required this.ink});

  final String level;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final value = switch (level.toUpperCase()) {
      'BEGINNER' => 1,
      'INTERMEDIATE' => 2,
      'ADVANCED' => 3,
      'FLUENT' => 4,
      _ => 0,
    };
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 2,
        children: [
          for (var index = 0; index < 4; index++)
            Container(
              width: 4,
              height: 6 + index * 3,
              decoration: ShapeDecoration(
                color: index < value
                    ? context.colors.primary
                    : ink.withValues(alpha: .24),
                shape: SadaShapes.pill,
              ),
            ),
        ],
      ),
    );
  }
}
