import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

Future<DemoActivity?> showActivityLauncher(
  BuildContext context, {
  String? language,
}) {
  return showModalBottomSheet<DemoActivity>(
    context: context,
    isScrollControlled: true,
    builder: (c) {
      final colors = c.colors;
      final choices = [
        (
          DemoActivity.hotSeat,
          c.l.hotSeat,
          Icons.local_fire_department,
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
        (
          DemoActivity.quiz,
          c.l.quiz,
          Icons.bolt,
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
        (
          DemoActivity.wordClue,
          c.l.wordClue,
          Icons.translate,
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
        (
          DemoActivity.twoTruths,
          c.l.twoTruths,
          Icons.theater_comedy,
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
        (
          DemoActivity.storyChain,
          c.l.storyChain,
          Icons.auto_stories,
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
        (
          DemoActivity.poll,
          c.l.poll,
          Icons.poll,
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      ];
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SectionHeading(c.l.startActivity),
              const SizedBox(height: Space.xs),
              Text(c.l.activityDemo, style: c.text.bodySmall),
              if (language != null) ...[
                const SizedBox(height: Space.xs),
                Text(languageLabel(c, language)),
              ],
              const SizedBox(height: Space.md),
              for (final (index, choice) in choices.indexed) ...[
                ListTile(
                  minTileHeight: 64,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: Space.xs,
                  ),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: ShapeDecoration(
                      color: choice.$4,
                      shape: SadaShapes.voiceGlyph,
                    ),
                    alignment: Alignment.center,
                    child: Icon(choice.$3, color: choice.$5),
                  ),
                  title: Text(
                    choice.$2,
                    style: c.text.titleMedium?.copyWith(
                      color: c.colors.onSurface,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(c, choice.$1),
                ),
                if (index < choices.length - 1) const Divider(indent: 64),
              ],
            ],
          ),
        ),
      );
    },
  );
}
