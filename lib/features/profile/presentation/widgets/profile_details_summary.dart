import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';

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
              style: context.text.titleLarge,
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
            _AvailabilityCard(days: days, timezone: details.timezone),
        ],
      ),
    );
  }
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({required this.days, required this.timezone});

  final Map<int, Set<String>> days;
  final String? timezone;

  static const _allSlots = {'MORNING', 'AFTERNOON', 'EVENING', 'NIGHT'};

  bool _isAllDay(Set<String> slots) => slots.containsAll(_allSlots);

  String _dayRange(BuildContext context, List<int> sortedDays) {
    if (sortedDays.length == 7) return context.l.profileEveryDay;
    final ranges = <String>[];
    for (var start = 0; start < sortedDays.length;) {
      var end = start;
      while (end + 1 < sortedDays.length &&
          sortedDays[end + 1] == sortedDays[end] + 1) {
        end++;
      }
      final first = availabilityDayLabel(context, sortedDays[start]);
      ranges.add(
        start == end
            ? first
            : '$first – ${availabilityDayLabel(context, sortedDays[end])}',
      );
      start = end + 1;
    }
    return ranges.join(', ');
  }

  String _period(BuildContext context, String slot) {
    final (start, end) = switch (slot) {
      'MORNING' => (7, 12),
      'AFTERNOON' => (12, 18),
      'EVENING' => (18, 23),
      'NIGHT' => (23, 7),
      _ => (-1, -1),
    };
    if (start < 0) return availabilitySlotLabel(context, slot);
    final material = MaterialLocalizations.of(context);
    final use24Hours = MediaQuery.alwaysUse24HourFormatOf(context);
    String hour(int value) => material.formatTimeOfDay(
      TimeOfDay(hour: value, minute: 0),
      alwaysUse24HourFormat: use24Hours,
    );
    return '${hour(start)} – ${hour(end)}';
  }

  void _openWeeklySchedule(BuildContext context, List<int> sortedDays) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: .72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.lg,
                  0,
                  Space.sm,
                  Space.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          context.l.profileWeeklyAvailability,
                          style: context.text.titleLarge,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              if (timezone case final zone?)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  child: Text(
                    context.l.profileAvailabilityTimezone(zone),
                    style: context.text.bodySmall,
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.lg,
                    vertical: Space.sm,
                  ),
                  children: [
                    for (final day in sortedDays)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        key: ValueKey('weekly-availability-$day'),
                        title: Text(
                          DateFormat.EEEE(
                            Localizations.localeOf(context).toLanguageTag(),
                          ).format(DateTime(2024, 1, day)),
                        ),
                        subtitle: Text(
                          _isAllDay(days[day]!)
                              ? context.l.profileAllDay
                              : days[day]!
                                    .map((slot) => _period(context, slot))
                                    .join(' · '),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedDays = days.keys.toList()..sort();
    final slots = days.values.expand((slots) => slots).toSet();
    final allDay = days.values.every(_isAllDay);
    final periods = allDay
        ? context.l.profileAllDay
        : slots.length == 1
        ? _period(context, slots.single)
        : slots.map((slot) => availabilitySlotLabel(context, slot)).join(', ');
    final ink = context.colors.onTertiaryContainer;
    return Material(
      color: context.colors.tertiaryContainer,
      shape: SadaShapes.surface,
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.sm,
          children: [
            Text(
              context.l.profileLetsTalk,
              style: context.text.titleSmall?.copyWith(color: ink),
            ),
            Row(
              spacing: Space.md,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: context.colors.surface,
                  foregroundColor: context.colors.onSurface,
                  child: const Icon(Icons.schedule),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        allDay
                            ? context.l.profileUsuallyFlexible
                            : context.l.profileAvailability,
                        style: context.text.titleSmall?.copyWith(color: ink),
                      ),
                      Text(
                        _dayRange(context, sortedDays),
                        style: context.text.bodyMedium?.copyWith(color: ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: Space.md, color: ink.withValues(alpha: .24)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.sm,
              children: [
                Icon(Icons.wb_twilight, color: ink, size: 20),
                Expanded(
                  child: Text(
                    [periods, ?timezone].join(' · '),
                    style: context.text.bodyMedium?.copyWith(color: ink),
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('profile-view-weekly-availability'),
                style: TextButton.styleFrom(
                  foregroundColor: ink,
                  minimumSize: const Size(0, Space.xxxxl),
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => _openWeeklySchedule(context, sortedDays),
                icon: const Icon(Icons.expand_more),
                label: Text(context.l.profileWeeklyAvailability),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
