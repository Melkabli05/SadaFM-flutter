import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/achievements/data/achievements_api.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';

final earnedBadgesProvider = FutureProvider.autoDispose((ref) async {
  final response = await AchievementsApi(ref.watch(roomClientProvider))
      .progress();
  final data = response.data as Map<String, dynamic>;
  return (data['badges'] as List).cast<Map<String, dynamic>>();
}, retry: (_, _) => null);
