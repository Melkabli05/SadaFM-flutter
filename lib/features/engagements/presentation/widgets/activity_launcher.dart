import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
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
          colors.primaryContainer,
          colors.onPrimaryContainer,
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
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
      ];
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(c.l.startActivity, style: c.text.headlineMedium),
              Text(c.l.activityDemo, style: c.text.bodySmall),
              if (language != null) Text(languageLabel(c, language)),
              const SizedBox(height: 16),
              for (final (type, label, icon, bg, fg) in choices)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    color: bg,
                    child: ListTile(
                      minTileHeight: 72,
                      leading: Icon(icon, size: 30, color: fg),
                      title: Text(
                        label,
                        style: c.text.titleMedium?.copyWith(color: fg),
                      ),
                      trailing: Icon(Icons.arrow_forward, color: fg),
                      onTap: () => Navigator.pop(c, type),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
