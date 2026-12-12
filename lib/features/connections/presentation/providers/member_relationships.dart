import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/people/data/presence_api.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';

final publicMemberProvider = FutureProvider.autoDispose.family((
  ref,
  String id,
) async {
  final response = await ProfileApi(ref.watch(userClientProvider)).profile(id);
  final data = response.data as Map<String, dynamic>,
      stats = data['socialStats'] as Map<String, dynamic>;
  String? liveRoomId;
  try {
    final presence =
        (await PresenceApi(ref.watch(roomClientProvider)).presence(id)).data
            as Map<String, dynamic>;
    if (presence['live'] == true && presence['roomId'] is String) {
      liveRoomId = presence['roomId'] as String;
    }
  } catch (_) {}
  return (
    member: MemberProfile.fromJson(data),
    following: stats['followedByMe'] as bool,
    followers: stats['followerCount'] as int,
    liveRoomId: liveRoomId,
  );
}, retry: (_, _) => null);
final blockedMembersProvider = FutureProvider.autoDispose((ref) async {
  final response = await ConnectionsApi(ref.watch(userClientProvider)).blocks();
  return [
    for (final m in response.data as List)
      (
        id: m['id'] as String,
        name: m['displayName'] as String,
        avatarUrl: m['avatarUrl'] as String?,
      ),
  ];
}, retry: (_, _) => null);
