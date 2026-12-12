import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';

class ProfileDetailsSummary extends StatelessWidget {
  const ProfileDetailsSummary(this.details, {super.key});

  final ProfileDetails details;

  @override
  Widget build(BuildContext context) {
    if (details.interests.isEmpty &&
        details.learningObjectives.isEmpty &&
        details.availability.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (details.interests.isNotEmpty)
          _ProfileTagSection(
            title: context.l.profileInterests,
            values: details.interests
                .map((code) => profileInterestLabel(context, code))
                .toList(),
          ),
        if (details.learningObjectives.isNotEmpty)
          _ProfileTagSection(
            title: context.l.profileLearningGoals,
            values: details.learningObjectives
                .map((code) => profileObjectiveLabel(context, code))
                .toList(),
          ),
        if (details.availability.isNotEmpty) ...[
          Text(context.l.profileAvailability, style: context.text.titleMedium),
          const SizedBox(height: 4),
          Text(describeAvailability(context, details)),
          const SizedBox(height: 4),
          Text(
            context.l.profileAvailabilityTimezone(
              details.timezone ?? context.l.profileTimezoneUnknown,
            ),
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _ProfileTagSection extends StatelessWidget {
  const _ProfileTagSection({required this.title, required this.values});

  final String title;
  final List<String> values;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: context.text.titleMedium),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [for (final value in values) Chip(label: Text(value))],
        ),
      ],
    ),
  );
}
