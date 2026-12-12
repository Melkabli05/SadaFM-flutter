import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/achievements/presentation/providers/earned_badges.dart';

class EarnedBadgesScreen extends ConsumerWidget {
  const EarnedBadgesScreen({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(c.l.achievements)),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () => ref.refresh(earnedBadgesProvider.future),
        child: PageBody(
          children: [
            ref
                .watch(earnedBadgesProvider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => RequestFeedback(
                    e,
                    () => ref.invalidate(earnedBadgesProvider),
                  ),
                  data: (badges) => Column(
                    children: [
                      if (badges.isEmpty)
                        EmptyContent(
                          icon: Icons.workspace_premium_outlined,
                          text: c.l.noBadges,
                        ),
                      for (final badge in badges) _AchievementRow(badge: badge),
                    ],
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({required this.badge});

  final Map<String, dynamic> badge;

  @override
  Widget build(BuildContext context) {
    final unlocked = badge['unlocked'] == true;
    final details = [
      badge['description'],
      badge['progressLabel'],
    ].whereType<String>().where((value) => value.isNotEmpty).toList();
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.symmetric(vertical: Space.xs),
      minVerticalPadding: Space.sm,
      leading: Container(
        width: 56,
        height: 56,
        decoration: ShapeDecoration(
          color: unlocked
              ? context.colors.tertiaryContainer
              : context.colors.surfaceContainerHigh,
          shape: unlocked ? SadaShapes.badge : SadaShapes.extraExtraLarge,
        ),
        alignment: Alignment.center,
        child: Icon(
          unlocked ? Icons.workspace_premium : Icons.lock_outline,
          color: unlocked
              ? context.colors.onTertiaryContainer
              : context.colors.onSurfaceVariant,
        ),
      ),
      title: Text(
        badge['title'] as String,
        style: context.text.titleMedium?.copyWith(
          color: unlocked
              ? context.colors.onSurface
              : context.colors.onSurfaceVariant,
        ),
      ),
      subtitle: details.isEmpty ? null : Text(details.join('\n')),
    );
  }
}
