import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class AchievementPreview extends StatelessWidget {
  const AchievementPreview({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l.demoPreview, style: context.text.labelSmall),
        const SizedBox(height: Space.sm),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            for (final (icon, label, bg, fg) in [
              (
                Icons.bolt,
                context.l.quizStreak,
                c.tertiaryContainer,
                c.onTertiaryContainer,
              ),
              (
                Icons.forum,
                context.l.roomRegular,
                c.secondaryContainer,
                c.onSecondaryContainer,
              ),
              (
                Icons.calendar_today,
                context.l.activeDays,
                c.primaryContainer,
                c.onPrimaryContainer,
              ),
            ])
              SizedBox(
                width: 96,
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(SadaRadii.surface),
                      ),
                      child: Icon(icon, color: fg, size: 30),
                    ),
                    const SizedBox(height: Space.compact),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: context.text.labelMedium,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
