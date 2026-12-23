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
    this.manageLabel,
    this.busy = false,
    this.paired = false,
    this.ownerLayout = false,
    super.key,
  });

  final String code;
  final String? level;
  final VoidCallback? onManage;
  final String? manageLabel;
  final bool busy, paired, ownerLayout;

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
    final role = ownerLayout
        ? (learning ? context.l.profileImLearning : context.l.profileISpeak)
        : (learning ? context.l.theyAreLearning : context.l.theySpeak);
    final shape = paired
        ? (learning ? SadaShapes.connectedBottom : SadaShapes.connectedTop)
        : SadaShapes.large;
    final tile = Card.filled(
      color: tone.container,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      semanticContainer: false,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xs,
        ),
        minTileHeight: 56,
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
              role,
              style: context.text.bodySmall?.copyWith(color: tone.onContainer),
            ),
            if (learning) ...[
              const ExcludeSemantics(child: Text('·')),
              Text(
                label,
                style: context.text.bodySmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ],
          ],
        ),
        trailing: busy
            ? SizedBox.square(
                dimension: Space.lg,
                child: SadaLoadingIndicator(
                  strokeWidth: 2,
                  color: tone.ink,
                  showLabel: false,
                ),
              )
            : onManage != null
            ? ExcludeSemantics(
                child: Icon(Icons.expand_more, color: tone.onContainer),
              )
            : null,
        onTap: busy ? null : onManage,
      ),
    );
    return onManage == null
        ? tile
        : Tooltip(
            message: manageLabel ?? context.l.manageLanguage,
            child: tile,
          );
  }
}

/// Native extra-small expressive action, not an assist chip.
class ProfileAddLanguageButton extends StatelessWidget {
  const ProfileAddLanguageButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: onPressed,
    icon: const Icon(Icons.add),
    label: Text(label),
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      sizeVariant: ButtonSizeVariant.xSmall,
      shapeVariant: ButtonShapeVariant.round,
      backgroundColor: context.colors.tertiaryContainer,
      foregroundColor: context.colors.onTertiaryContainer,
      animationDuration: SadaMotion.shouldReduceMotion(context)
          ? Duration.zero
          : null,
      shape: SadaMotion.shouldReduceMotion(context) ? SadaShapes.pill : null,
    ),
  );
}
