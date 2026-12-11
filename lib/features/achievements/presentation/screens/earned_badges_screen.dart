import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/achievements/data/achievements_api.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';

final earnedBadgesProvider = FutureProvider.autoDispose((ref) async {
  final response = await AchievementsApi(ref.watch(roomClientProvider))
      .progress();
  final data = response.data as Map<String, dynamic>;
  return (data['badges'] as List).cast<Map<String, dynamic>>();
}, retry: (_, _) => null);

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
                      for (final badge in badges)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 6,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: badge['unlocked'] == true
                                ? c.colors.tertiaryContainer
                                : c.colors.surfaceContainer,
                            child: Icon(
                              badge['unlocked'] == true
                                  ? Icons.workspace_premium
                                  : Icons.lock_outline,
                            ),
                          ),
                          title: Text(badge['title'] as String),
                          subtitle: Text(
                            [
                              badge['description'],
                              badge['progressLabel'],
                            ].join('\n'),
                          ),
                        ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}
