import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// One readable profile target with an independent, trailing social action.
class PeopleIdentityRow extends StatelessWidget {
  const PeopleIdentityRow({
    required this.name,
    this.username,
    required this.onOpenProfile,
    this.avatarUrl,
    this.imageOrigin,
    this.actions,
    this.supporting,
    this.country,
    this.relationship,
    this.relationshipIcon,
    this.badge,
    super.key,
  });

  final String name;
  final String? username;
  final String? relationship, country, badge;
  final IconData? relationshipIcon;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final VoidCallback onOpenProfile;
  final Widget? actions, supporting;

  @override
  Widget build(BuildContext context) {
    final identity = MergeSemantics(
      child: Semantics(
        button: true,
        label: context.l.roomBannerHostProfile(name),
        child: InkWell(
          borderRadius: const BorderRadius.all(
            Radius.circular(SadaRadii.medium),
          ),
          onTap: onOpenProfile,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Space.xxxxl),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.sm,
                children: [
                  PersonAvatar(
                    name,
                    imageUrl: avatarUrl,
                    imageOrigin: imageOrigin,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: Space.xs,
                      children: [
                        Text(name, style: context.text.titleMedium),
                        if (username != null || country != null)
                          Wrap(
                            spacing: Space.sm,
                            runSpacing: Space.xs,
                            children: [
                              if (username case final handle?)
                                Text(
                                  '@$handle',
                                  textDirection: TextDirection.ltr,
                                  style: context.text.bodySmall?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                              if (country case final name?)
                                Text(name, style: context.text.bodySmall),
                            ],
                          ),
                        ?supporting,
                        if (relationship case final label?)
                          SadaStatusCue(
                            icon: relationshipIcon ?? Icons.person_outline,
                            label: label,
                          ),
                        if (badge case final label?)
                          SadaStatusCue(
                            icon: Icons.circle,
                            label: label,
                            color: SadaAccent.coral.colors(context.colors).ink,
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
    );
    final rowActions = actions;
    if (rowActions == null) return identity;
    return LayoutBuilder(
      builder: (context, bounds) {
        if (bounds.maxWidth < SadaBreakpoints.extraCompact - Space.xxxxl ||
            SadaLayout.stacksForLargeText(context, at: 14)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              identity,
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: rowActions,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: identity),
            const SizedBox(width: Space.xs),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: bounds.maxWidth / 2),
              child: rowActions,
            ),
          ],
        );
      },
    );
  }
}

/// The two language roles are readable independently of their brand colors.
class PeopleLanguages extends StatelessWidget {
  const PeopleLanguages({
    required this.spoken,
    required this.learning,
    super.key,
  });

  final List<String> spoken, learning;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.sm,
    runSpacing: Space.xs,
    children: [
      if (spoken.isNotEmpty)
        _LanguageSummary(
          label: context.l.theySpeak,
          languages: spoken,
          foreground: context.colors.primary,
        ),
      if (learning.isNotEmpty)
        _LanguageSummary(
          label: context.l.theyAreLearning,
          languages: learning,
          foreground: context.colors.tertiary,
        ),
    ],
  );
}

class _LanguageSummary extends StatelessWidget {
  const _LanguageSummary({
    required this.label,
    required this.languages,
    required this.foreground,
  });

  final String label;
  final List<String> languages;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: context.text.bodySmall?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
      children: [
        TextSpan(text: '$label '),
        TextSpan(
          text: languages
              .map((code) => languageLabel(context, code))
              .join(', '),
          style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
