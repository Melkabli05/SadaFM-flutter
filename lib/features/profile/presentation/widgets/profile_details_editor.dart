import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

const profileInterestCodes = [
  'MUSIC',
  'FILM_TV',
  'BOOKS',
  'SPORT',
  'FOOTBALL',
  'RUNNING',
  'COOKING',
  'TRAVEL',
  'TECHNOLOGY',
  'SCIENCE',
  'HISTORY',
  'ART',
  'PHOTOGRAPHY',
  'GAMING',
  'BUSINESS',
  'CAREER',
  'EDUCATION',
  'FAMILY',
  'NATURE',
  'FASHION',
  'COMEDY',
  'NEWS_POLITICS',
  'RELIGION_CULTURE',
  'HEALTH_FITNESS',
];

const profileObjectiveCodes = [
  'TRAVEL',
  'WORK',
  'STUDY_EXAMS',
  'MOVING_ABROAD',
  'FAMILY_FRIENDS',
  'CULTURE_MEDIA',
  'CONFIDENCE_SPEAKING',
  'JUST_FOR_FUN',
];

const _availabilitySlots = ['MORNING', 'AFTERNOON', 'EVENING', 'NIGHT'];
const _availabilityDays = [1, 2, 3, 4, 5, 6, 7];

class ProfileDetailsEditor extends StatelessWidget {
  const ProfileDetailsEditor({
    required this.interests,
    required this.learningObjectives,
    required this.availability,
    required this.timezone,
    required this.deviceTimezone,
    required this.timezoneLoading,
    required this.isSaving,
    required this.onToggleInterest,
    required this.onToggleObjective,
    required this.onApplyPreset,
    required this.onToggleAvailability,
    this.onUseDeviceTimezone,
    this.onRetryTimezone,
    super.key,
  });

  final Set<String> interests;
  final Set<String> learningObjectives;
  final Set<AvailabilityEntry> availability;
  final String? timezone;
  final String? deviceTimezone;
  final bool timezoneLoading;
  final bool isSaving;
  final ValueChanged<String> onToggleInterest;
  final ValueChanged<String> onToggleObjective;
  final ValueChanged<List<AvailabilityEntry>> onApplyPreset;
  final ValueChanged<AvailabilityEntry> onToggleAvailability;
  final VoidCallback? onUseDeviceTimezone;
  final VoidCallback? onRetryTimezone;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: const SadaAccentIcon(
      icon: Icons.chat_bubble_outline,
      accent: SadaAccent.lavender,
      extent: Space.xxxl,
      shape: SadaShapes.expressiveSurface,
    ),
    title: Text(context.l.profileConversationPreferences),
    shape: SadaShapes.expressiveSurface,
    collapsedShape: SadaShapes.expressiveSurface,
    backgroundColor: context.colors.surfaceContainerLow,
    collapsedBackgroundColor: context.colors.surfaceContainerLow,
    childrenPadding: const EdgeInsets.only(bottom: 12),
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildOptions(
              context,
              title: context.l.profileInterests,
              help: context.l.profileInterestsHelp(8),
              options: profileInterestCodes,
              selected: interests,
              labelFor: (code) => profileInterestLabel(context, code),
              onSelected: onToggleInterest,
              limit: 8,
            ),
            const SizedBox(height: Space.lg),
            _buildOptions(
              context,
              title: context.l.profileLearningGoals,
              help: context.l.profileLearningGoalsHelp(4),
              options: profileObjectiveCodes,
              selected: learningObjectives,
              labelFor: (code) => profileObjectiveLabel(context, code),
              onSelected: onToggleObjective,
              limit: 4,
            ),
            const SizedBox(height: Space.lg),
            Text(
              context.l.profileAvailability,
              style: context.text.titleMedium,
            ),
            const SizedBox(height: Space.sm),
            _buildPresets(context),
            const SizedBox(height: Space.sm),
            _buildSchedule(context),
            if (availability.isNotEmpty) _buildTimezone(context),
          ],
        ),
      ),
    ],
  );

  Widget _buildOptions(
    BuildContext context, {
    required String title,
    required String help,
    required List<String> options,
    required Set<String> selected,
    required String Function(String) labelFor,
    required ValueChanged<String> onSelected,
    required int limit,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: context.text.titleMedium),
      Text(help, style: context.text.bodySmall),
      const SizedBox(height: Space.sm),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final code in options)
            FilterChip(
              label: Text(labelFor(code)),
              selected: selected.contains(code),
              showCheckmark: false,
              onSelected:
                  isSaving ||
                      (!selected.contains(code) && selected.length >= limit)
                  ? null
                  : (_) => onSelected(code),
            ),
        ],
      ),
    ],
  );

  Widget _buildPresets(BuildContext context) {
    final selectedPreset = _matchingPreset(availability);
    final presets = [
      (
        id: 'WEEKDAY_EVENINGS',
        label: context.l.availabilityWeekdayEvenings,
        days: [1, 2, 3, 4, 5],
        slots: ['EVENING'],
      ),
      (
        id: 'WEEKENDS',
        label: context.l.availabilityWeekends,
        days: [6, 7],
        slots: _availabilitySlots,
      ),
      (
        id: 'EVERY_EVENING',
        label: context.l.availabilityEveryEvening,
        days: _availabilityDays,
        slots: ['EVENING'],
      ),
      (
        id: 'ANYTIME',
        label: context.l.availabilityAnytime,
        days: _availabilityDays,
        slots: _availabilitySlots,
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final preset in presets)
          FilterChip(
            label: Text(preset.label),
            selected: selectedPreset == preset.id,
            showCheckmark: false,
            onSelected: isSaving
                ? null
                : (selected) => onApplyPreset(
                    selected
                        ? [
                            for (final day in preset.days)
                              for (final slot in preset.slots)
                                (dayOfWeek: day, slot: slot),
                          ]
                        : const [],
                  ),
          ),
      ],
    );
  }

  Widget _buildSchedule(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 42),
            for (final slot in _availabilitySlots)
              Expanded(
                child: Text(
                  availabilitySlotLabel(context, slot),
                  textAlign: TextAlign.center,
                  style: context.text.labelSmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xxs),
        for (final day in _availabilityDays)
          Row(
            children: [
              SizedBox(
                width: 42,
                child: Text(availabilityDayLabel(context, day)),
              ),
              for (final slot in _availabilitySlots)
                _AvailabilityButton(
                  day: day,
                  slot: slot,
                  selected: availability.contains((dayOfWeek: day, slot: slot)),
                  enabled: !isSaving,
                  onPressed: () =>
                      onToggleAvailability((dayOfWeek: day, slot: slot)),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildTimezone(BuildContext context) {
    final displayedTimezone = timezone ?? deviceTimezone;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        displayedTimezone == null
            ? timezoneLoading
                  ? context.l.profileTimezoneLoading
                  : context.l.profileTimezoneUnavailable
            : context.l.profileAvailabilityTimezone(displayedTimezone),
        style: context.text.bodySmall,
      ),
      trailing: timezoneLoading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : displayedTimezone == null && onRetryTimezone != null
          ? IconButton(
              tooltip: context.l.profileTimezoneRetry,
              onPressed: isSaving ? null : onRetryTimezone,
              icon: const Icon(Icons.refresh),
            )
          : timezone != null &&
                timezone != deviceTimezone &&
                deviceTimezone != null &&
                onUseDeviceTimezone != null
          ? TextButton(
              onPressed: isSaving ? null : onUseDeviceTimezone,
              child: Text(context.l.profileUseDeviceTimezone),
            )
          : null,
    );
  }

  String? _matchingPreset(Set<AvailabilityEntry> entries) {
    final presets = {
      'WEEKDAY_EVENINGS': [
        for (final day in [1, 2, 3, 4, 5]) (dayOfWeek: day, slot: 'EVENING'),
      ],
      'WEEKENDS': [
        for (final day in [6, 7])
          for (final slot in _availabilitySlots) (dayOfWeek: day, slot: slot),
      ],
      'EVERY_EVENING': [
        for (final day in _availabilityDays) (dayOfWeek: day, slot: 'EVENING'),
      ],
      'ANYTIME': [
        for (final day in _availabilityDays)
          for (final slot in _availabilitySlots) (dayOfWeek: day, slot: slot),
      ],
    };
    for (final preset in presets.entries) {
      if (entries.length == preset.value.length &&
          entries.containsAll(preset.value)) {
        return preset.key;
      }
    }
    return null;
  }
}

class _AvailabilityButton extends StatelessWidget {
  const _AvailabilityButton({
    required this.day,
    required this.slot,
    required this.selected,
    required this.enabled,
    required this.onPressed,
  });

  final int day;
  final String slot;
  final bool selected;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final dayLabel = availabilityDayLabel(context, day);
    final slotLabel = availabilitySlotLabel(context, slot);
    return Expanded(
      child: IconButton(
        tooltip: '$dayLabel, $slotLabel',
        isSelected: selected,
        selectedIcon: const Icon(Icons.check),
        onPressed: enabled ? onPressed : null,
        style: IconButton.styleFrom(
          backgroundColor: selected
              ? context.colors.tertiaryContainer
              : context.colors.surfaceContainerLow,
          foregroundColor: selected
              ? context.colors.onTertiaryContainer
              : context.colors.onSurfaceVariant,
        ),
        icon: Icon(switch (slot) {
          'MORNING' => Icons.wb_sunny_outlined,
          'AFTERNOON' => Icons.light_mode_outlined,
          'EVENING' => Icons.wb_twilight,
          _ => Icons.nights_stay_outlined,
        }),
      ),
    );
  }
}
