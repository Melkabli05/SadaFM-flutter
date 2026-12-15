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
    super.key,
  });

  final String practiceLanguage;
  final String speakerLanguage;
  final VoidCallback? onChoosePractice;
  final VoidCallback? onChooseSpeaker;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final sideBySide = constraints.maxWidth >= 300 && scale < 1.3;
      final practice = _LanguageChoice(
        key: const ValueKey('practice-language-choice'),
        role: context.l.practiceLanguageRole,
        code: practiceLanguage,
        color: context.colors.tertiaryContainer,
        foreground: context.colors.onTertiaryContainer,
        onPressed: onChoosePractice,
      );
      final speakers = _LanguageChoice(
        key: const ValueKey('speaker-language-choice'),
        role: context.l.speakerLanguageRole,
        code: speakerLanguage,
        color: context.colors.primaryContainer,
        foreground: context.colors.onPrimaryContainer,
        onPressed: onChooseSpeaker,
      );
      final swap = IconButton.filledTonal(
        tooltip: context.l.swapLanguages,
        onPressed: onSwap,
        icon: const Icon(Icons.swap_horiz),
      );
      if (sideBySide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: practice),
            const SizedBox(width: Space.xs),
            swap,
            const SizedBox(width: Space.xs),
            Expanded(child: speakers),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          practice,
          Align(alignment: AlignmentDirectional.center, child: swap),
          speakers,
        ],
      );
    },
  );
}

class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice({
    super.key,
    required this.role,
    required this.code,
    required this.color,
    required this.foreground,
    required this.onPressed,
  });

  final String role;
  final String code;
  final Color color;
  final Color foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = languageLabel(context, code);
    final nativeName = languageNativeLabel(code);
    final differentNativeName = nativeName.toLowerCase() != label.toLowerCase();
    final option = languageOption(code);
    return Semantics(
      button: onPressed != null,
      label: '$role: $label${differentNativeName ? ', $nativeName' : ''}',
      hint: context.l.chooseLanguage,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          color: color,
          shape: SadaShapes.large,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 100),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.md,
                  Space.sm,
                  Space.xs,
                  Space.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            role,
                            style: context.text.labelMedium?.copyWith(
                              color: foreground.withValues(alpha: .82),
                            ),
                          ),
                          const SizedBox(height: Space.xs),
                          Text(
                            label,
                            style: context.text.titleMedium?.copyWith(
                              color: foreground,
                            ),
                          ),
                          if (differentNativeName) ...[
                            const SizedBox(height: Space.xs),
                            Text(
                              nativeName,
                              textDirection: option?.rtl == true
                                  ? TextDirection.rtl
                                  : null,
                              style: context.text.bodySmall?.copyWith(
                                color: foreground.withValues(alpha: .82),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.expand_more, color: foreground),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
