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
    final colors = context.colors;
    final owned = !compactPublic;
    final accent = SadaAccent.ocean.colors(colors);
    final avatar = PersonAvatar(
      name,
      radius: largeText
          ? 28
          : owned
          ? 40
          : 38,
      imageUrl: avatarUrl,
      imageOrigin: imageOrigin,
    );
    final country = countryLabel(context, countryCode);
    final portrait = owned
        ? DecoratedBox(
            key: const ValueKey('owner-profile-portrait'),
            decoration: ShapeDecoration(
              color: accent.container,
              shape: SadaShapes.expressiveSurface,
            ),
            child: Padding(
              padding: const EdgeInsets.all(Space.xxs),
              child: avatar,
            ),
          )
        : avatar;
    final identityAvatar = avatarBuilder?.call(portrait) ?? portrait;
    final showLanguagePair =
        spokenLanguages.isNotEmpty || learningLanguages.isNotEmpty;
    return Material(
      key: ValueKey(
        owned ? 'owner-profile-identity' : 'public-profile-identity',
      ),
      color: owned && MediaQuery.highContrastOf(context)
          ? colors.surfaceContainerLow
          : Color.alphaBlend(
              (owned ? accent.container : colors.primaryContainer).withValues(
                alpha: owned ? .38 : .22,
              ),
              colors.surfaceContainerLow,
            ),
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (compactPublic)
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: colors.surface,
                      shape: const CircleBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(Space.xxs),
                      child: identityAvatar,
                    ),
                  )
                else
                  identityAvatar,
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          name,
                          style: context.text.brandTitle?.copyWith(
                            color: colors.onSurface,
                          ),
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
                      if (!owned && !largeText && showLanguagePair) ...[
                        const SizedBox(height: Space.xs),
                        _LanguagePair(
                          spoken: spokenLanguages,
                          learning: learningLanguages,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if ((owned || largeText) && showLanguagePair) ...[
              const SizedBox(height: Space.sm),
              _LanguagePair(
                spoken: spokenLanguages,
                learning: learningLanguages,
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
  const _LanguagePair({required this.spoken, required this.learning});

  final List<String> spoken;
  final List<String> learning;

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
            accent: SadaAccent.ocean,
          ),
        if (spoken.isNotEmpty && learning.isNotEmpty)
          const ExcludeSemantics(child: Icon(Icons.compare_arrows, size: 15)),
        if (learning.isNotEmpty)
          _LanguageChip(
            language: languageLabel(context, learning.first),
            role: context.l.theyAreLearning,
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
  });

  final String language;
  final String role;
  final SadaAccent accent;

  @override
  Widget build(BuildContext context) {
    final tone = accent.colors(context.colors);
    return Semantics(
      container: true,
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
            language,
            style: context.text.labelMedium?.copyWith(color: tone.onContainer),
          ),
        ),
      ),
    );
  }
}
