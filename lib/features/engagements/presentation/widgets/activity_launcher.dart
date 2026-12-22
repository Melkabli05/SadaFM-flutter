import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';

Future<DemoActivity?> showActivityLauncher(
  BuildContext context, {
  String? language,
}) {
  return showModalBottomSheet<DemoActivity>(
    context: context,
    isScrollControlled: true,
    builder: (c) {
      final choices = [
        (
          DemoActivity.hotSeat,
          c.l.hotSeat,
          activityIcon('HOT_SEAT'),
          activityAccent('HOT_SEAT'),
        ),
        (
          DemoActivity.quiz,
          c.l.quiz,
          activityIcon('QUIZ_ROUND'),
          activityAccent('QUIZ_ROUND'),
        ),
        (
          DemoActivity.wordClue,
          c.l.wordClue,
          activityIcon('WORD_CHALLENGE'),
          activityAccent('WORD_CHALLENGE'),
        ),
        (
          DemoActivity.twoTruths,
          c.l.twoTruths,
          activityIcon('TWO_TRUTHS'),
          activityAccent('TWO_TRUTHS'),
        ),
        (
          DemoActivity.storyChain,
          c.l.storyChain,
          activityIcon('FINISH_SENTENCE'),
          activityAccent('FINISH_SENTENCE'),
        ),
        (
          DemoActivity.poll,
          c.l.poll,
          activityIcon('POLL'),
          activityAccent('POLL'),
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
                  leading: SadaAccentIcon(
                    icon: choice.$3,
                    accent: choice.$4,
                    extent: Space.xxxxl,
                  ),
                  title: Text(
                    choice.$2,
                    style: c.text.roomSectionTitle?.copyWith(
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
