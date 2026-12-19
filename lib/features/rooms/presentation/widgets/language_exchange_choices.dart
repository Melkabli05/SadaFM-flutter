import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class LanguageExchangeChoices extends StatelessWidget {
  const LanguageExchangeChoices({
    required this.practiceLanguage,
    required this.speakerLanguage,
    required this.onChoosePractice,
    required this.onChooseSpeaker,
    required this.onSwap,
    required this.swapRevision,
    super.key,
  });

  final String practiceLanguage;
  final String speakerLanguage;
  final VoidCallback? onChoosePractice;
  final VoidCallback? onChooseSpeaker;
  final VoidCallback? onSwap;
  final int swapRevision;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainerLow,
      shape: SadaShapes.extraLarge,
      child: Padding(
        padding: const EdgeInsets.all(Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final sideBySide =
                    constraints.maxWidth >= 240 &&
                    !SadaLayout.stacksForLargeText(context, at: 20);
                final practice = _LanguageChoice(
                  key: const ValueKey('practice-language-choice'),
                  role: context.l.practiceLanguageRole,
                  code: practiceLanguage,
                  accent: SadaAccent.ocean,
                  onPressed: onChoosePractice,
                );
                final speakers = _LanguageChoice(
                  key: const ValueKey('speaker-language-choice'),
                  role: context.l.speakerLanguageRole,
                  code: speakerLanguage,
                  accent: SadaAccent.coral,
                  onPressed: onChooseSpeaker,
                );
                final swap = IconButton.filled(
                  tooltip: context.l.swapLanguages,
                  onPressed: onSwap,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    minimumSize: const Size.square(Space.xxxxl),
                  ),
                  icon: TweenAnimationBuilder<double>(
                    key: ValueKey(swapRevision),
                    tween: Tween(begin: swapRevision == 0 ? 0 : -.5, end: 0),
                    duration: SadaMotion.duration(
                      context,
                      SadaMotion.emphasized,
                    ),
                    curve: SadaMotion.spatialCurve,
                    child: const Icon(Icons.swap_horiz),
                    builder: (_, turns, child) => Transform.rotate(
                      angle: turns * 2 * math.pi,
                      child: child,
                    ),
                  ),
                );
                if (sideBySide) {
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: practice),
                        const SizedBox(width: Space.xs),
                        Center(child: swap),
                        const SizedBox(width: Space.xs),
                        Expanded(child: speakers),
                      ],
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    practice,
                    const SizedBox(height: Space.xs),
                    Center(child: swap),
                    const SizedBox(height: Space.xs),
                    speakers,
                  ],
                );
              },
            ),
            const SizedBox(height: Space.sm),
            Text(
              context.l.roomLanguagePair(
                languageLabel(context, practiceLanguage),
                languageLabel(context, speakerLanguage),
              ),
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice({
    super.key,
    required this.role,
    required this.code,
    required this.accent,
    required this.onPressed,
  });

  final String role;
  final String code;
  final SadaAccent accent;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = languageLabel(context, code);
    final tone = accent.colors(context.colors);
    final foreground = tone.onContainer;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: '$role: $label',
      hint: context.l.chooseLanguage,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          color: tone.container,
          shape: SadaShapes.surface,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(gradient: accent.wash(context)),
            child: InkWell(
              onTap: onPressed,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 116),
                child: Padding(
                  padding: const EdgeInsets.all(Space.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        role,
                        style: context.text.labelMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                      AnimatedSwitcher(
                        duration: SadaMotion.duration(
                          context,
                          SadaMotion.standard,
                        ),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: AlignmentDirectional.bottomStart,
                          children: [...previous, ?current],
                        ),
                        child: Column(
                          key: ValueKey(code),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              code.toUpperCase(),
                              textAlign: TextAlign.start,
                              style: context.text.headlineSmall?.copyWith(
                                color: foreground,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              label,
                              style: context.text.titleSmall?.copyWith(
                                color: foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
