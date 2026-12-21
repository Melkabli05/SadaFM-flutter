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
    final colors = mode == ThemeMode.dark ? dark : light;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 96),
        child: AspectRatio(
          aspectRatio: 2,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Space.xs),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                gradient: mode == ThemeMode.system
                    ? LinearGradient(
                        colors: [light.surface, dark.surface],
                        stops: const [0.5, 0.5],
                      )
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.xs),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _bar(colors.primary.withValues(alpha: 0.56)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(flex: 2, child: _bar(colors.primary)),
                        const SizedBox(width: 3),
                        Expanded(
                          child: _bar(colors.primary.withValues(alpha: 0.30)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(Color color) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(SadaRadii.indicator),
    ),
    child: const SizedBox(height: 3),
  );
}
