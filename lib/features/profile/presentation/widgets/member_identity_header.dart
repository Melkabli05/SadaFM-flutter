import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/country_labels.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class MemberIdentityHeader extends StatelessWidget {
  const MemberIdentityHeader({
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.imageOrigin,
    this.countryCode,
    this.spokenLanguages = const [],
    this.learningLanguages = const [],
    this.avatarBuilder,
    this.actions,
    this.summary,
    this.compactPublic = false,
    super.key,
  });

  final String name;
  final String username;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final String? countryCode;
  final List<String> spokenLanguages;
  final List<String> learningLanguages;
  final Widget Function(Widget avatar)? avatarBuilder;
  final Widget? actions;
  final Widget? summary;
  final bool compactPublic;

  @override
  Widget build(BuildContext context) {
    final largeText = SadaLayout.stacksForLargeText(context);
    final avatar = PersonAvatar(
      name,
      radius: largeText ? 28 : 38,
      imageUrl: avatarUrl,
      imageOrigin: imageOrigin,
    );
    final country = countryLabel(context, countryCode);
    return Material(
      color: compactPublic
          ? Colors.transparent
          : context.colors.surfaceContainerLow,
      shape: compactPublic ? null : SadaShapes.surface,
      child: Padding(
        padding: compactPublic
            ? EdgeInsets.zero
            : const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                avatarBuilder?.call(avatar) ?? avatar,
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          name,
                          style:
                              (compactPublic
                                      ? context.text.profileName
                                      : context.text.brandTitle)
                                  ?.copyWith(color: context.colors.onSurface),
                        ),
                      ),
                      Wrap(
                        spacing: Space.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (username.isNotEmpty)
                            Text(
                              '@$username',
                              textDirection: TextDirection.ltr,
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          if (country != null)
                            Text.rich(
                              TextSpan(
                                children: [
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: ExcludeSemantics(
                                      child: Icon(
                                        Icons.location_on_outlined,
                                        size: Space.lg,
                                        color: context.colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  TextSpan(text: ' $country'),
                                ],
                              ),
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      if ((compactPublic || !largeText) &&
                          (spokenLanguages.isNotEmpty ||
                              learningLanguages.isNotEmpty)) ...[
                        const SizedBox(height: Space.xs),
                        _LanguagePair(
                          spoken: spokenLanguages,
                          learning: learningLanguages,
                          showRoles: compactPublic,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (!compactPublic &&
                largeText &&
                (spokenLanguages.isNotEmpty ||
                    learningLanguages.isNotEmpty)) ...[
              const SizedBox(height: Space.sm),
              _LanguagePair(
                spoken: spokenLanguages,
                learning: learningLanguages,
                showRoles: false,
              ),
            ],
            if (summary != null) ...[
              const SizedBox(height: Space.sm),
              summary!,
            ],
            if (actions != null) ...[
              const SizedBox(height: Space.sm),
              actions!,
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguagePair extends StatelessWidget {
  const _LanguagePair({
    required this.spoken,
    required this.learning,
    required this.showRoles,
  });

  final List<String> spoken;
  final List<String> learning;
  final bool showRoles;

  @override
  Widget build(BuildContext context) {
    final extra =
        (spoken.isEmpty ? 0 : spoken.length - 1) +
        (learning.isEmpty ? 0 : learning.length - 1);
    return Wrap(
      spacing: Space.xs,
      runSpacing: Space.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (spoken.isNotEmpty)
          _LanguageChip(
            language: languageLabel(context, spoken.first),
            role: context.l.theySpeak,
            visibleLabel: showRoles
                ? context.l.peopleSpeaksLabel(
                    languageLabel(context, spoken.first),
                  )
                : null,
            accent: SadaAccent.ocean,
          ),
        if (!showRoles && spoken.isNotEmpty && learning.isNotEmpty)
          const ExcludeSemantics(child: Icon(Icons.compare_arrows, size: 15)),
        if (learning.isNotEmpty)
          _LanguageChip(
            language: languageLabel(context, learning.first),
            role: context.l.theyAreLearning,
            visibleLabel: showRoles
                ? context.l.peopleLearningLabel(
                    languageLabel(context, learning.first),
                  )
                : null,
            accent: SadaAccent.lavender,
          ),
        if (extra > 0)
          Semantics(
            label: context.l.moreLanguages,
            child: Text(
              '+${MaterialLocalizations.of(context).formatDecimal(extra)}',
              style: context.text.labelMedium,
            ),
          ),
      ],
    );
  }
}

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({
    required this.language,
    required this.role,
    required this.accent,
    this.visibleLabel,
  });

  final String language;
  final String role;
  final SadaAccent accent;
  final String? visibleLabel;

  @override
  Widget build(BuildContext context) {
    final tone = accent.colors(context.colors);
    return Semantics(
      label: '$role: $language',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: tone.container,
          shape: SadaShapes.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.xs,
          ),
          child: Text(
            visibleLabel ?? language,
            style: context.text.labelMedium?.copyWith(color: tone.onContainer),
          ),
        ),
      ),
    );
  }
}
