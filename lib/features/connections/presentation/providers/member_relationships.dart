import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/people/data/presence_api.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';

final memberRelationshipActionsProvider = Provider((ref) {
  return MemberRelationshipActions(
    ConnectionsApi(ref.watch(userClientProvider)),
  );
});

class MemberRelationshipActions {
  const MemberRelationshipActions(this._api);

  final ConnectionsApi _api;

  Future<void> setFollowing(String memberId, bool following) async {
    await _api.follow(memberId, following);
  }

  Future<void> setBlocked(String memberId, bool blocked) async {
    await _api.block(memberId, blocked);
  }

  Future<bool> liveNotificationsMuted(String memberId) async {
    final response = await _api.liveNotifications(memberId);
    final data = response.data;
    if (data is! Map<String, dynamic> || data['muted'] is! bool) {
      throw const FormatException('Invalid live notification preference');
    }
    return data['muted'] as bool;
  }

  Future<void> setLiveNotificationsMuted(
    String memberId, {
    required bool muted,
  }) async {
    await _api.updateLiveNotifications(memberId, muted: muted);
  }
}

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
