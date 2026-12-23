import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoButton,
        CupertinoDatePicker,
        CupertinoDatePickerMode,
        CupertinoSheetRoute,
        CupertinoTheme,
        CupertinoThemeData,
        GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/platform/device_timezone.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/design_system/content_sheet.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_surfaces.dart';

class QuietHoursTile extends ConsumerWidget {
  const QuietHoursTile({required this.value, required this.enabled, super.key});

  final QuietHours? value;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(sessionProvider).asData?.value;
    final current = value;
    return SettingsDestinationTile(
      icon: Icons.bedtime_outlined,
      title: context.l.quietHoursTitle,
      subtitle: current == null
          ? context.l.quietHoursOff
          : '${current.start.format(context)} – ${current.end.format(context)} · ${current.timezone}',
      onTap: !enabled || account == null
          ? null
          : () {
              if (!kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
                Navigator.of(context, rootNavigator: true).push(
                  CupertinoSheetRoute<void>(
                    enableDrag: false,
                    showDragHandle: false,
                    scrollableBuilder: (context, controller) => Material(
                      color: context.colors.surface,
                      child: PrimaryScrollController(
                        controller: controller,
                        child: _QuietHoursSheet(
                          initial: current,
                          account: account,
                        ),
                      ),
                    ),
                  ),
                );
              } else {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  sheetAnimationStyle: SadaMotion.controlSheet(context),
                  builder: (_) =>
                      _QuietHoursSheet(initial: current, account: account),
                );
              }
            },
    );
  }
}

class _QuietHoursSheet extends ConsumerStatefulWidget {
  const _QuietHoursSheet({required this.initial, required this.account});

  final QuietHours? initial;
  final String account;

  @override
  ConsumerState<_QuietHoursSheet> createState() => _QuietHoursSheetState();
}

class _QuietHoursSheetState extends ConsumerState<_QuietHoursSheet> {
  static const _overnightStart = TimeOfDay(hour: 22, minute: 0);
  static const _overnightEnd = TimeOfDay(hour: 7, minute: 0);
  late var _start = widget.initial?.start ?? _overnightStart;
  late var _end = widget.initial?.end ?? _overnightEnd;
  late Future<String?> _zone = currentIanaTimezone();
  bool _saving = false;
  Object? _error;

  Future<void> _pickTime({required bool start}) async {
    final initial = start ? _start : _end;
    final platform = Theme.of(context).platform;
    final time =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS
        ? await _showCupertinoTimePicker(
            context,
            initial: initial,
            title: start ? context.l.quietHoursStart : context.l.quietHoursEnd,
          )
        : await showTimePicker(
            context: context,
            initialTime: initial,
            helpText: start
                ? context.l.quietHoursStart
                : context.l.quietHoursEnd,
          );
    if (time == null || !mounted) return;
    setState(() {
      if (start) {
        _start = time;
      } else {
        _end = time;
      }
    });
  }

  Future<void> _save(QuietHours? hours) async {
    if (_saving || ref.read(sessionProvider).asData?.value != widget.account) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(accountPreferencesProvider.notifier).saveQuietHours(hours);
      if (mounted &&
          ref.read(sessionProvider).asData?.value == widget.account) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(sessionProvider).asData?.value != widget.account) {
      return const SizedBox.shrink();
    }
    final cupertino = ModalRoute.of(context) is CupertinoSheetRoute;
    return PopScope(
      canPop: !_saving,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: sadaSheetScrollController(context),
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.sm,
            Space.lg,
            Space.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (cupertino)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: CupertinoButton(
                    minimumSize: const Size.square(48),
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: Text(context.l.cancel),
                  ),
                ),
              Row(
                spacing: Space.sm,
                children: [
                  Ink(
                    width: Space.xxxxl,
                    height: Space.xxxxl,
                    decoration: ShapeDecoration(
                      color: context.colors.tertiaryContainer,
                      shape: SadaShapes.expressiveSurface,
                    ),
                    child: Icon(
                      Icons.bedtime_outlined,
                      color: context.colors.onTertiaryContainer,
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.l.quietHoursTitle,
                        style: context.text.sheetTitle,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(context.l.quietHoursSummary),
              const SizedBox(height: Space.sm),
              Wrap(
                spacing: Space.xs,
                children: [
                  for (final (label, start, end) in [
                    (
                      context.l.quietPresetOvernight,
                      _overnightStart,
                      _overnightEnd,
                    ),
                    (
                      context.l.quietPresetLate,
                      const TimeOfDay(hour: 23, minute: 30),
                      const TimeOfDay(hour: 8, minute: 0),
                    ),
                    (
                      context.l.quietPresetWorkday,
                      const TimeOfDay(hour: 9, minute: 0),
                      const TimeOfDay(hour: 17, minute: 0),
                    ),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      shape: _start == start && _end == end
                          ? SadaShapes.pill
                          : SadaShapes.small,
                      selectedColor: context.colors.primaryContainer,
                      checkmarkColor: context.colors.onPrimaryContainer,
                      backgroundColor: Colors.transparent,
                      side: _start == start && _end == end
                          ? BorderSide.none
                          : BorderSide(color: context.colors.outline),
                      showCheckmark: true,
                      chipAnimationStyle: SadaMotion.shouldReduceMotion(context)
                          ? ChipAnimationStyle(
                              enableAnimation: AnimationStyle.noAnimation,
                              selectAnimation: AnimationStyle.noAnimation,
                              avatarDrawerAnimation: AnimationStyle.noAnimation,
                            )
                          : null,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      selected: _start == start && _end == end,
                      onSelected: _saving
                          ? null
                          : (_) => setState(() {
                              _start = start;
                              _end = end;
                            }),
                    ),
                ],
              ),
              const SizedBox(height: Space.sm),
              LayoutBuilder(
                builder: (context, bounds) {
                  final stacked =
                      bounds.maxWidth < 320 ||
                      SadaLayout.stacksForLargeText(context, at: 14);
                  final start = _timeControl(
                    context,
                    start: true,
                    shape: stacked
                        ? SadaShapes.connectedTop
                        : SadaShapes.actionGroupStart,
                  );
                  final end = _timeControl(
                    context,
                    start: false,
                    shape: stacked
                        ? SadaShapes.connectedBottom
                        : SadaShapes.actionGroupEnd,
                  );
                  return stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: Space.xxs,
                          children: [start, end],
                        )
                      : IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: Space.xxs,
                            children: [
                              Expanded(child: start),
                              Expanded(child: end),
                            ],
                          ),
                        );
                },
              ),
              const SizedBox(height: Space.xs),
              if (_start == _end)
                Text(
                  context.l.quietHoursDifferent,
                  style: TextStyle(color: context.colors.error),
                ),
              FutureBuilder<String?>(
                future: widget.initial == null ? _zone : null,
                builder: (context, result) {
                  final zone = widget.initial?.timezone ?? result.data;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (zone != null)
                        Text(zone, style: context.text.bodySmall)
                      else if (result.connectionState ==
                          ConnectionState.waiting)
                        _progress(context)
                      else
                        TextButton.icon(
                          icon: const Icon(Icons.refresh),
                          onPressed: () =>
                              setState(() => _zone = currentIanaTimezone()),
                          label: Text(context.l.quietHoursRetryZone),
                        ),
                      if (_error case final error?)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            requestMessage(context, error),
                            style: context.text.bodyMedium?.copyWith(
                              color: context.colors.error,
                            ),
                          ),
                        ),
                      const SizedBox(height: Space.md),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 56),
                          sizeVariant: ButtonSizeVariant.medium,
                          shapeVariant: ButtonShapeVariant.round,
                          animationDuration:
                              SadaMotion.shouldReduceMotion(context)
                              ? Duration.zero
                              : null,
                          shape: SadaMotion.shouldReduceMotion(context)
                              ? SadaShapes.pill
                              : null,
                        ),
                        onPressed: _saving || zone == null || _start == _end
                            ? null
                            : () => _save((
                                start: _start,
                                end: _end,
                                timezone: zone,
                              )),
                        child: Text(context.l.save),
                      ),
                      if (widget.initial != null)
                        TextButton(
                          onPressed: _saving ? null : () => _save(null),
                          child: Text(context.l.quietHoursTurnOff),
                        ),
                      if (!cupertino)
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: Text(context.l.cancel),
                        ),
                      if (_saving) _progress(context),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progress(BuildContext context) =>
      SadaMotion.shouldReduceMotion(context)
      ? const SadaLoadingIndicator(showLabel: true)
      : LinearProgressIndicator(semanticsLabel: context.l.loading);

  Widget _timeControl(
    BuildContext context, {
    required bool start,
    required OutlinedBorder shape,
  }) => FilledButton.tonal(
    key: ValueKey(start ? 'quiet-hours-start' : 'quiet-hours-end'),
    style: context.tonalActionStyle.copyWith(
      shape: WidgetStatePropertyAll(shape),
      alignment: AlignmentDirectional.topStart,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(48, 64)),
    ),
    onPressed: _saving ? null : () => _pickTime(start: start),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xxs,
      children: [
        Row(
          spacing: Space.xs,
          children: [
            Expanded(
              child: Text(
                start ? context.l.quietHoursStart : context.l.quietHoursEnd,
                style: context.text.labelLarge,
              ),
            ),
            const ExcludeSemantics(child: Icon(Icons.schedule, size: 16)),
          ],
        ),
        Text(
          (start ? _start : _end).format(context),
          style: context.text.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// The wheel edits a local value. Cancelling this sheet cannot change the
/// schedule, and applying the time still requires Save on the schedule form.
Future<TimeOfDay?> _showCupertinoTimePicker(
  BuildContext context, {
  required TimeOfDay initial,
  required String title,
}) {
  var selection = initial;
  final l = context.l;
  final use24Hours =
      hourFormat(
        of: MaterialLocalizations.of(context).timeOfDayFormat(
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        ),
      ) !=
      HourFormat.h;
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    sheetAnimationStyle: SadaMotion.controlSheet(context),
    builder: (sheetContext) {
      final itemExtent = math.max(
        32.0,
        MediaQuery.textScalerOf(sheetContext).scale(21) * 1.4,
      );
      return Localizations.override(
        context: sheetContext,
        delegates: const [GlobalCupertinoLocalizations.delegate],
        child: CupertinoTheme(
          data: CupertinoThemeData(
            brightness: Theme.of(sheetContext).brightness,
            primaryColor: sheetContext.colors.primary,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Space.md,
                0,
                Space.md,
                Space.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: sheetContext.text.sheetTitle),
                  ),
                  SizedBox(
                    height: itemExtent * 5,
                    child: CupertinoDatePicker(
                      key: const ValueKey('quiet-hours-wheel'),
                      mode: CupertinoDatePickerMode.time,
                      initialDateTime: DateTime(
                        2000,
                        1,
                        1,
                        initial.hour,
                        initial.minute,
                      ),
                      use24hFormat: use24Hours,
                      itemExtent: itemExtent,
                      onDateTimeChanged: (value) =>
                          selection = TimeOfDay.fromDateTime(value),
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: Space.sm,
                    children: [
                      CupertinoButton(
                        minimumSize: const Size.square(Space.xxxxl),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: Text(l.cancel),
                      ),
                      CupertinoButton.filled(
                        minimumSize: const Size.square(Space.xxxxl),
                        onPressed: () =>
                            Navigator.of(sheetContext).pop(selection),
                        child: Text(l.apply),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
