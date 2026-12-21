import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/settings_surfaces.dart';

const _languages = {'en': 'English', 'fr': 'Français', 'ar': 'العربية'};

String _themeLabel(BuildContext context, ThemeMode mode) => switch (mode) {
  ThemeMode.system => context.l.system,
  ThemeMode.light => context.l.light,
  ThemeMode.dark => context.l.dark,
};

String appearanceSummary(
  BuildContext context,
  ThemeMode theme,
  Locale? locale,
) {
  final code = (locale ?? Localizations.localeOf(context)).languageCode;
  final language = _languages[code] ?? code;
  return '${_themeLabel(context, theme)} · $language';
}

class SettingsAppearance extends StatelessWidget {
  const SettingsAppearance({
    required this.theme,
    required this.locale,
    required this.onTheme,
    required this.onLocale,
    this.allowSystemLocale = false,
    super.key,
  });

  final ThemeMode theme;
  final Locale? locale;
  final ValueChanged<ThemeMode>? onTheme;
  final ValueChanged<Locale?>? onLocale;
  final bool allowSystemLocale;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LayoutBuilder(
        builder: (context, bounds) {
          const gap = Space.xs;
          final width = (bounds.maxWidth - 2 * gap) / 3;
          final stacked =
              width < 92 || SadaLayout.stacksForLargeText(context, at: 14);
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final mode in ThemeMode.values)
                SizedBox(
                  width: stacked ? bounds.maxWidth : width,
                  child: _option(context, mode, stacked),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: Space.lg),
      SettingsSurface(
        title: context.l.language,
        icon: Icons.translate,
        accent: context.colors.tertiary,
        children: [
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xxs,
            children: [
              if (allowSystemLocale) _language(context, null, context.l.system),
              for (final entry in _languages.entries)
                _language(context, Locale(entry.key), entry.value),
            ],
          ),
        ],
      ),
    ],
  );

  Widget _language(BuildContext context, Locale? value, String label) =>
      ChoiceChip(
        label: Text(label),
        shape: SadaShapes.pill,
        selectedColor: context.colors.tertiaryContainer,
        checkmarkColor: context.colors.onTertiaryContainer,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        selected: locale?.languageCode == value?.languageCode,
        onSelected: onLocale == null
            ? null
            : (selected) {
                if (selected) onLocale!(value);
              },
      );

  Widget _option(BuildContext context, ThemeMode mode, bool stacked) {
    final selected = mode == theme;
    final label = Text(
      _themeLabel(context, mode),
      textAlign: stacked ? TextAlign.start : TextAlign.center,
    );
    final icon = switch (mode) {
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
      ThemeMode.system => Icons.settings_brightness_outlined,
    };
    return Semantics(
      selected: selected,
      child: FilledButton.tonal(
        key: ValueKey('theme-${mode.name}'),
        onPressed: onTheme == null
            ? null
            : () {
                if (!selected) onTheme!(mode);
              },
        style:
            FilledButton.styleFrom(
              minimumSize: Size(0, stacked ? Space.xxxxl : 96),
              padding: const EdgeInsets.all(Space.sm),
              animationDuration: SadaMotion.duration(context, SadaMotion.fast),
              backgroundColor: selected
                  ? context.colors.primaryContainer
                  : context.colors.surfaceContainerLow,
              foregroundColor: selected
                  ? context.colors.onPrimaryContainer
                  : context.colors.onSurface,
            ).copyWith(
              shape: SadaShapes.press(
                context,
                rest: selected && !stacked
                    ? SadaShapes.expressiveSurface
                    : SadaShapes.large,
              ),
            ),
        child: stacked
            ? Row(
                spacing: Space.md,
                children: [
                  Icon(icon),
                  Expanded(child: label),
                  if (selected) const Icon(Icons.check_circle_outline),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                spacing: Space.sm,
                children: [
                  _ThemeSample(mode),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: Space.xs,
                    children: [
                      if (selected)
                        const Icon(Icons.check_circle_outline, size: 16),
                      Flexible(child: label),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _ThemeSample extends StatelessWidget {
  const _ThemeSample(this.mode);

  final ThemeMode mode;

  @override
  Widget build(BuildContext context) {
    final light = SadaTheme.light.colorScheme;
    final dark = SadaTheme.dark.colorScheme;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 96),
        child: AspectRatio(
          aspectRatio: 1.65,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(SadaRadii.medium),
            child: switch (mode) {
              ThemeMode.light => _preview(light),
              ThemeMode.dark => _preview(dark),
              ThemeMode.system => Stack(
                fit: StackFit.expand,
                children: [
                  _preview(light),
                  ClipRect(
                    clipper: _ThemeSplit(Directionality.of(context)),
                    child: _preview(dark),
                  ),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }

  /// A small room card and tab dock, using the candidate theme's real roles.
  Widget _preview(ColorScheme colors) => DecoratedBox(
    decoration: BoxDecoration(color: colors.surface),
    child: Padding(
      padding: const EdgeInsets.all(Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _mark(colors.onSurface, width: 23, height: 3),
          ),
          const SizedBox(height: 3),
          Expanded(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: colors.surfaceContainerHigh,
                shape: SadaShapes.small,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  spacing: 2,
                  children: [
                    _mark(colors.secondaryContainer, width: 7, height: 7),
                    _mark(colors.tertiaryContainer, width: 7, height: 7),
                    const Spacer(),
                    _mark(colors.primary, width: 12, height: 5),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _mark(colors.primaryContainer, width: 12, height: 5),
              for (var index = 0; index < 3; index++)
                _mark(colors.onSurfaceVariant, width: 3, height: 3),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _mark(Color color, {required double width, required double height}) =>
      DecoratedBox(
        decoration: ShapeDecoration(color: color, shape: SadaShapes.pill),
        child: SizedBox(width: width, height: height),
      );
}

class _ThemeSplit extends CustomClipper<Rect> {
  const _ThemeSplit(this.direction);

  final TextDirection direction;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    direction == TextDirection.ltr ? size.width / 2 : 0,
    0,
    size.width / 2,
    size.height,
  );

  @override
  bool shouldReclip(_ThemeSplit oldClipper) =>
      oldClipper.direction != direction;
}
