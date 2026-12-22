import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_weekly_availability.dart';

class ProfileDetailsSummary extends StatelessWidget {
  const ProfileDetailsSummary(this.details, {super.key});

  final ProfileDetails details;

  @override
  Widget build(BuildContext context) {
    final days = <int, Set<String>>{};
    for (final entry in details.availability) {
      if (entry.dayOfWeek >= DateTime.monday &&
          entry.dayOfWeek <= DateTime.sunday) {
        days.putIfAbsent(entry.dayOfWeek, () => {}).add(entry.slot);
      }
    }
    if (details.interests.isEmpty &&
        details.learningObjectives.isEmpty &&
        days.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          Semantics(
            header: true,
            child: Text(
              context.l.profileConversation,
              style: context.text.sectionTitle,
            ),
          ),
          if (details.interests.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.xs,
              children: [
                Text(
                  context.l.profileTalkAbout,
                  style: context.text.labelLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    for (final code in details.interests)
                      Chip(
                        label: Text(profileInterestLabel(context, code)),
                        side: BorderSide.none,
                        backgroundColor: context.colors.surfaceContainer,
                      ),
                  ],
                ),
              ],
            ),
          if (details.learningObjectives.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.sm,
              children: [
                Icon(
                  Icons.school_outlined,
                  size: 20,
                  color: context.colors.onSurfaceVariant,
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: context.l.profileLearningGoals,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(
                          text:
                              ' · ${details.learningObjectives.map((code) => profileObjectiveLabel(context, code)).join(', ')}',
                        ),
                      ],
                    ),
                    style: context.text.bodyMedium,
                  ),
                ),
              ],
            ),
          if (days.isNotEmpty)
            ProfileWeeklyAvailability(days: days, timezone: details.timezone),
        ],
      ),
    );
  }
}
