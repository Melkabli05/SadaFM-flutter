import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/achievements/data/achievements_api.dart';
import 'package:sadafm_mobile/features/achievements/models/engagement_progress.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';

final earnedProgressProvider = FutureProvider.autoDispose<EngagementProgress>((
  ref,
) async {
  final response = await AchievementsApi(ref.watch(roomClientProvider))
      .progress();
  return EngagementProgress.fromJson(response.data);
}, retry: (_, _) => null);
