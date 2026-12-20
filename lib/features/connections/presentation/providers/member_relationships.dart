import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/people/data/presence_api.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';

typedef MemberRelationship = ({bool following, bool followsMe});

final memberRelationshipChangesProvider =
    NotifierProvider<
      MemberRelationshipChanges,
      Map<String, MemberRelationship>
    >(MemberRelationshipChanges.new);

class MemberRelationshipChanges
    extends Notifier<Map<String, MemberRelationship>> {
  @override
  Map<String, MemberRelationship> build() {
    ref.watch(sessionProvider.select((session) => session.asData?.value));
    return const {};
  }

  void confirm(String id, MemberRelationship relation) {
    if (state[id] == relation) return;
    state = {...state, id: relation};
  }

  void forget(String id) {
    if (!state.containsKey(id)) return;
    state = {...state}..remove(id);
  }

  void clear() => state = const {};
}

final memberRelationshipProvider = FutureProvider.autoDispose
    .family<MemberRelationship, String>((ref, id) async {
      final api = ProfileApi(ref.watch(userClientProvider));
      final updated = ref.watch(
        memberRelationshipChangesProvider.select((map) => map[id]),
      );
      if (updated != null) return updated;
      final response = await api.social(id);
      final data = response.data;
      if (data is! Map<String, dynamic> ||
          data['followedByMe'] is! bool ||
          data['followsMe'] is! bool) {
        throw const FormatException('Invalid relationship response');
      }
      return (
        following: data['followedByMe'] as bool,
        followsMe: data['followsMe'] as bool,
      );
    }, retry: (_, _) => null);

final memberRelationshipActionsProvider = Provider((ref) {
  return MemberRelationshipActions(
    ConnectionsApi(ref.watch(userClientProvider)),
    (id) {
      if (!ref.mounted) return;
      ref.read(memberRelationshipChangesProvider.notifier).forget(id);
      ref.invalidate(memberRelationshipProvider(id));
    },
  );
});

class MemberRelationshipActions {
  const MemberRelationshipActions(this._api, [this._reconcile]);

  final ConnectionsApi _api;
  final void Function(String)? _reconcile;

  Future<void> setFollowing(String memberId, bool following) async {
    await _api.follow(memberId, following);
    _reconcile?.call(memberId);
  }

  Future<void> setBlocked(String memberId, bool blocked) async {
    await _api.block(memberId, blocked);
    _reconcile?.call(memberId);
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
  final member = MemberProfile.fromJson(data);
  if (member.id != id) {
    throw const FormatException('Public profile does not match the request');
  }
  return (
    member: member,
    following: stats['followedByMe'] as bool,
    followers: stats['followerCount'] as int,
    followsMe: stats['followsMe'] == true,
  );
}, retry: (_, _) => null);

// A slow or unavailable presence lookup must never block public identity.
final publicMemberLiveRoomProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, id) async {
      final response = await PresenceApi(ref.watch(roomClientProvider))
          .presence(id);
      final data = response.data;
      if (data is Map<String, dynamic> &&
          data['live'] == true &&
          data['roomId'] is String) {
        final roomId = data['roomId'] as String;
        if (roomId.isNotEmpty) return roomId;
      }
      return null;
    }, retry: (_, _) => null);

final blockedMembersProvider = FutureProvider.autoDispose((ref) async {
  final response = await ConnectionsApi(ref.watch(userClientProvider)).blocks();
  return [
    for (final m in response.data as List)
      (
        id: m['id'] as String,
        name: m['displayName'] as String,
        username: m['username'] as String?,
        language: m['nativeLanguage'] as String?,
        countryCode: m['countryCode'] as String?,
        avatarUrl: m['avatarUrl'] as String?,
      ),
  ];
}, retry: (_, _) => null);
