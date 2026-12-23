import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:intl/intl.dart';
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
  Widget build(BuildContext context) {
    final scheduledDays = availability.map((entry) => entry.dayOfWeek).toSet();
    return Column(
      spacing: Space.sm,
      children: [
        _EditDisclosure(
          key: const PageStorageKey('profile-edit-conversation'),
          title: context.l.profileConversationPreferences,
          icon: Icons.chat_bubble_outline,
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
          ],
        ),
        _EditDisclosure(
          key: const PageStorageKey('profile-edit-availability'),
          title: context.l.profileWeeklySchedule,
          icon: Icons.calendar_month_outlined,
          horizontalPadding: Space.sm,
          summary: scheduledDays.isEmpty
              ? null
              : _availabilityDays
                    .where(scheduledDays.contains)
                    .map((day) => availabilityDayLabel(context, day))
                    .join(' · '),
          children: [
            _buildPresets(context),
            const SizedBox(height: Space.md),
            _AvailabilityDayEditor(
              availability: availability,
              enabled: !isSaving,
              onToggle: onToggleAvailability,
            ),
            if (availability.isNotEmpty) _buildTimezone(context),
          ],
        ),
      ],
    );
  }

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
              showCheckmark: true,
              selectedColor: context.colors.tertiaryContainer,
              checkmarkColor: context.colors.onTertiaryContainer,
              labelStyle: context.text.labelLarge?.copyWith(
                color: selected.contains(code)
                    ? context.colors.onTertiaryContainer
                    : context.colors.onSurfaceVariant,
              ),
              shape: selected.contains(code)
                  ? SadaShapes.pill
                  : SadaShapes.small,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              chipAnimationStyle: _chipMotion(context),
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
          ChoiceChip(
            label: Text(preset.label),
            selected: selectedPreset == preset.id,
            showCheckmark: true,
            selectedColor: context.colors.tertiaryContainer,
            checkmarkColor: context.colors.onTertiaryContainer,
            labelStyle: context.text.labelLarge?.copyWith(
              color: selectedPreset == preset.id
                  ? context.colors.onTertiaryContainer
                  : context.colors.onSurfaceVariant,
            ),
            shape: selectedPreset == preset.id
                ? SadaShapes.pill
                : SadaShapes.small,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            chipAnimationStyle: _chipMotion(context),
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
              child: SadaLoadingIndicator(strokeWidth: 2),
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

class _EditDisclosure extends StatelessWidget {
  const _EditDisclosure({
    required this.title,
    required this.icon,
    required this.children,
    this.summary,
    this.horizontalPadding = Space.md,
    super.key,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final String? summary;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: SadaAccentIcon(
      icon: icon,
      accent: SadaAccent.lavender,
      extent: Space.xxxl,
      shape: SadaShapes.expressiveSurface,
    ),
    title: Text(title),
    subtitle: summary == null ? null : Text(summary!),
    shape: SadaShapes.expressiveSurface,
    collapsedShape: SadaShapes.expressiveSurface,
    backgroundColor: context.colors.surfaceContainerLow,
    collapsedBackgroundColor: context.colors.surfaceContainerLow,
    expansionAnimationStyle: SadaMotion.shouldReduceMotion(context)
        ? AnimationStyle.noAnimation
        : null,
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    childrenPadding: EdgeInsets.fromLTRB(
      horizontalPadding,
      0,
      horizontalPadding,
      Space.md,
    ),
    children: children,
  );
}

/// Choosing a day only changes the visible controls, not the schedule draft.
class _AvailabilityDayEditor extends StatefulWidget {
  const _AvailabilityDayEditor({
    required this.availability,
    required this.enabled,
    required this.onToggle,
  });

  final Set<AvailabilityEntry> availability;
  final bool enabled;
  final ValueChanged<AvailabilityEntry> onToggle;

  @override
  State<_AvailabilityDayEditor> createState() => _AvailabilityDayEditorState();
}

class _AvailabilityDayEditorState extends State<_AvailabilityDayEditor> {
  late int _day = _availabilityDays.firstWhere(
    (day) => widget.availability.any((entry) => entry.dayOfWeek == day),
    orElse: () => DateTime.monday,
  );

  String _fullDay(BuildContext context, int day) =>
      DateFormat.EEEE(Localizations.localeOf(context).toLanguageTag())
          .format(DateTime(2024, 1, day));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = widget.availability.map((entry) => entry.dayOfWeek).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.sm,
      children: [
        LayoutBuilder(
          builder: (context, bounds) {
            final buttons = [
              for (final day in _availabilityDays)
                _dayButton(context, day, hasSlots: active.contains(day)),
            ];
            Widget row(Iterable<Widget> days) =>
                Row(children: [for (final day in days) Expanded(child: day)]);
            if (bounds.maxWidth >= Space.xxxxl * 7 &&
                !SadaLayout.stacksForLargeText(context)) {
              return row(buttons);
            }
            if (bounds.maxWidth >= Space.xxxxl * 4) {
              return Column(
                spacing: Space.xxs,
                children: [row(buttons.take(4)), row(buttons.skip(4))],
              );
            }
            return Wrap(
              spacing: Space.xxs,
              runSpacing: Space.xxs,
              children: buttons,
            );
          },
        ),
        Material(
          color: colors.surfaceContainerLowest,
          shape: SadaShapes.expressiveSurface,
          child: Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                AnimatedSwitcher(
                  duration: SadaMotion.duration(context, SadaMotion.fast),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [
                      for (final old in previous) ExcludeSemantics(child: old),
                      ?current,
                    ],
                  ),
                  child: Semantics(
                    key: ValueKey('profile-availability-heading-$_day'),
                    header: true,
                    child: Text(
                      _fullDay(context, _day),
                      style: context.text.titleSmall,
                    ),
                  ),
                ),
                LayoutBuilder(
                  builder: (context, bounds) {
                    final wide =
                        bounds.maxWidth >= 240 &&
                        !SadaLayout.stacksForLargeText(context);
                    final width = wide
                        ? (bounds.maxWidth - Space.xs) / 2
                        : bounds.maxWidth;
                    return Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      children: [
                        for (final slot in _availabilitySlots)
                          SizedBox(
                            width: width,
                            child: _slotButton(context, slot),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dayButton(BuildContext context, int day, {required bool hasSlots}) {
    final colors = context.colors;
    final selected = _day == day;
    final ink = selected ? colors.onTertiary : colors.onSurface;
    final periods = _availabilitySlots
        .where(
          (slot) => widget.availability.contains((dayOfWeek: day, slot: slot)),
        )
        .map((slot) => availabilitySlotLabel(context, slot));
    return Semantics(
      selected: selected,
      label: [_fullDay(context, day), ...periods].join(', '),
      child: TextButton(
        key: ValueKey('profile-availability-day-$day'),
        onPressed: widget.enabled ? () => setState(() => _day = day) : null,
        style:
            TextButton.styleFrom(
              minimumSize: const Size(Space.xxxxl, Space.xxxxl),
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              backgroundColor: selected
                  ? colors.tertiary
                  : colors.surfaceContainer,
              foregroundColor: ink,
              animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            ).copyWith(
              shape: SadaShapes.press(
                context,
                rest: selected ? SadaShapes.pill : SadaShapes.medium,
              ),
            ),
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.xxs,
            children: [
              Text(
                availabilityDayLabel(context, day),
                textAlign: TextAlign.center,
                style: context.text.labelSmall?.copyWith(
                  color: ink,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasSlots ? ink : Colors.transparent,
                ),
                child: const SizedBox.square(dimension: Space.xxs),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slotButton(BuildContext context, String slot) {
    final colors = context.colors;
    final entry = (dayOfWeek: _day, slot: slot);
    final selected = widget.availability.contains(entry);
    return Semantics(
      toggled: selected,
      child: FilledButton.tonalIcon(
        key: ValueKey('profile-availability-slot-$slot'),
        icon: Icon(
          selected
              ? Icons.check
              : switch (slot) {
                  'MORNING' => Icons.wb_sunny_outlined,
                  'AFTERNOON' => Icons.light_mode_outlined,
                  'EVENING' => Icons.wb_twilight,
                  _ => Icons.nights_stay_outlined,
                },
          size: Space.md,
        ),
        label: Text(
          availabilitySlotLabel(context, slot),
          textAlign: TextAlign.center,
        ),
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          sizeVariant: ButtonSizeVariant.small,
          shapeVariant: selected
              ? ButtonShapeVariant.round
              : ButtonShapeVariant.square,
          padding: const EdgeInsets.symmetric(horizontal: Space.xs),
          backgroundColor: selected
              ? colors.tertiaryContainer
              : colors.surfaceContainerLow,
          foregroundColor: selected
              ? colors.onTertiaryContainer
              : colors.onSurfaceVariant,
          animationDuration: SadaMotion.shouldReduceMotion(context)
              ? Duration.zero
              : null,
          shape: SadaMotion.shouldReduceMotion(context)
              ? (selected ? SadaShapes.pill : SadaShapes.medium)
              : null,
        ),
        onPressed: widget.enabled ? () => widget.onToggle(entry) : null,
      ),
    );
  }
}

ChipAnimationStyle? _chipMotion(BuildContext context) =>
    SadaMotion.shouldReduceMotion(context)
    ? ChipAnimationStyle(
        enableAnimation: AnimationStyle.noAnimation,
        selectAnimation: AnimationStyle.noAnimation,
        avatarDrawerAnimation: AnimationStyle.noAnimation,
      )
    : null;
