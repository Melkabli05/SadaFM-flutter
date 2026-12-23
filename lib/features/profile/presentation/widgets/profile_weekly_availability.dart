import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSheetRoute;
import 'package:sadafm_mobile/design_system/content_sheet.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';

/// Read-only schedule; the slots and timezone come from the saved profile.
class ProfileWeeklyAvailability extends StatelessWidget {
  const ProfileWeeklyAvailability({
    required this.days,
    required this.timezone,
    super.key,
  });

  final Map<int, Set<String>> days;
  final String? timezone;

  static const _slots = <String, (int, int, IconData)>{
    'MORNING': (7, 12, Icons.wb_sunny_outlined),
    'AFTERNOON': (12, 18, Icons.light_mode_outlined),
    'EVENING': (18, 23, Icons.wb_twilight),
    'NIGHT': (23, 7, Icons.dark_mode_outlined),
  };

  static bool _allDay(Set<String> slots) => slots.containsAll(_slots.keys);

  static List<String> _ordered(Set<String> values) => [
    ..._slots.keys.where(values.contains),
    ...values.where((value) => !_slots.containsKey(value)),
  ];

  static String _weekday(BuildContext context, int day) =>
      DateFormat.EEEE(Localizations.localeOf(context).toLanguageTag())
          .format(DateTime(2024, 1, day));

  static String _time(BuildContext context, String slot) {
    final period = _slots[slot];
    if (period == null) return availabilitySlotLabel(context, slot);
    final material = MaterialLocalizations.of(context);
    final use24Hours = MediaQuery.alwaysUse24HourFormatOf(context);
    String hour(int value) => material.formatTimeOfDay(
      TimeOfDay(hour: value, minute: 0),
      alwaysUse24HourFormat: use24Hours,
    );
    return '${hour(period.$1)} – ${hour(period.$2)}';
  }

  void _openSchedule(BuildContext context, List<int> sortedDays) {
    showSadaContentSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: SadaShapes.sheet,
      builder: (context) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.md,
                  0,
                  Space.xs,
                  Space.sm,
                ),
                child: Row(
                  spacing: Space.sm,
                  children: [
                    const SadaAccentIcon(
                      icon: Icons.calendar_month_outlined,
                      accent: SadaAccent.lavender,
                      shape: SadaShapes.expressiveSurface,
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          context.l.profileWeeklySchedule,
                          style: context.text.sectionTitle,
                        ),
                      ),
                    ),
                    if (ModalRoute.of(context) is! CupertinoSheetRoute)
                      IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  controller: sadaSheetScrollController(context),
                  shrinkWrap: true,
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.md,
                    0,
                    Space.md,
                    Space.md,
                  ),
                  children: [
                    if (timezone case final zone?) ...[
                      _TimezoneLine(
                        text: context.l.profileAvailabilityTimezone(zone),
                        color: context.colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                    for (final (index, day) in sortedDays.indexed) ...[
                      if (index > 0) const SizedBox(height: Space.xxs),
                      _dayRow(context, day, index, sortedDays.length),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dayRow(BuildContext context, int day, int index, int total) {
    final values = days[day]!;
    final colors = context.colors;
    return Card.filled(
      key: ValueKey('weekly-availability-$day'),
      color: colors.surfaceContainerHigh,
      shape: total == 1
          ? SadaShapes.expressiveSurface
          : index == 0
          ? SadaShapes.connectedTop
          : index == total - 1
          ? SadaShapes.connectedBottom
          : SadaShapes.small,
      child: Padding(
        padding: const EdgeInsets.all(Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.xs,
          children: [
            Text(_weekday(context, day), style: context.text.titleSmall),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                if (_allDay(values))
                  _TimePill(Icons.schedule, context.l.profileAllDay)
                else
                  for (final slot in _ordered(values))
                    _TimePill(
                      _slots[slot]?.$3 ?? Icons.schedule,
                      _time(context, slot),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedDays = days.keys.toList()..sort();
    final values = _ordered(days.values.expand((slots) => slots).toSet());
    final colors = context.colors;
    final ink = colors.onTertiaryContainer;
    return Card.filled(
      key: const ValueKey('profile-weekly-availability'),
      color: colors.tertiaryContainer,
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.sm,
          children: [
            Row(
              spacing: Space.sm,
              children: [
                ExcludeSemantics(
                  child: Icon(Icons.calendar_month_outlined, color: ink),
                ),
                Expanded(
                  child: Text(
                    context.l.profileAvailability,
                    style: context.text.titleMedium?.copyWith(color: ink),
                  ),
                ),
              ],
            ),
            Semantics(
              label:
                  '${context.l.profileAvailability}: '
                  '${sortedDays.map((day) => _weekday(context, day)).join(', ')}',
              excludeSemantics: true,
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final compact =
                      bounds.maxWidth < 280 ||
                      SadaLayout.stacksForLargeText(context);
                  final cell = compact
                      ? 0.0
                      : (bounds.maxWidth - Space.xxs * 6) / 7;
                  return Wrap(
                    spacing: Space.xxs,
                    runSpacing: Space.xxs,
                    children: [
                      for (
                        var day = DateTime.monday;
                        day <= DateTime.sunday;
                        day++
                      )
                        ConstrainedBox(
                          constraints: BoxConstraints(minWidth: cell),
                          child: _WeekDay(
                            day: day,
                            scheduled: days.containsKey(day),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            Text(
              days.values.every(_allDay)
                  ? context.l.profileAllDay
                  : values
                        .map((slot) => availabilitySlotLabel(context, slot))
                        .join(' · '),
              style: context.text.bodyMedium?.copyWith(color: ink),
            ),
            if (timezone case final zone?)
              _TimezoneLine(text: zone, color: ink),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                key: const ValueKey('profile-view-weekly-availability'),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.tertiary,
                  foregroundColor: colors.onTertiary,
                  minimumSize: const Size(48, 56),
                  sizeVariant: ButtonSizeVariant.medium,
                  shapeVariant: ButtonShapeVariant.round,
                  animationDuration: SadaMotion.shouldReduceMotion(context)
                      ? Duration.zero
                      : null,
                  shape: SadaMotion.shouldReduceMotion(context)
                      ? SadaShapes.pill
                      : null,
                ),
                onPressed: () => _openSchedule(context, sortedDays),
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

class _WeekDay extends StatelessWidget {
  const _WeekDay({required this.day, required this.scheduled});

  final int day;
  final bool scheduled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = scheduled ? colors.onTertiary : colors.onSurfaceVariant;
    return DecoratedBox(
      key: ValueKey('profile-weekday-$day'),
      decoration: ShapeDecoration(
        color: scheduled ? colors.tertiary : colors.surfaceContainerLow,
        shape: scheduled ? SadaShapes.large : SadaShapes.medium,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.xs,
          Space.xs,
          Space.xs,
          Space.xxs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xxs,
          children: [
            Text(
              availabilityDayLabel(context, day),
              style: context.text.labelSmall?.copyWith(
                color: ink,
                fontWeight: scheduled ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheduled ? ink : Colors.transparent,
              ),
              child: const SizedBox.square(dimension: Space.xxs),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  const _TimePill(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.tertiaryContainer,
        shape: SadaShapes.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xs,
          children: [
            ExcludeSemantics(
              child: Icon(icon, size: 16, color: colors.onTertiaryContainer),
            ),
            Flexible(
              child: Text(
                label,
                style: context.text.labelMedium?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimezoneLine extends StatelessWidget {
  const _TimezoneLine({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Space.xs,
    children: [
      ExcludeSemantics(child: Icon(Icons.public, size: 16, color: color)),
      Expanded(
        child: Text(
          text,
          style: context.text.bodySmall?.copyWith(color: color),
        ),
      ),
    ],
  );
}
