import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/data/preferences_api.dart';

enum RoomInvitePolicy { everyone, following, nobody }

class AccountPreferences {
  AccountPreferences.fromJson(Map<String, dynamic> data, this.etag)
    : theme = ThemeMode.values.byName((data['theme'] as String).toLowerCase()),
      locale = Locale(data['uiLanguage'] as String),
      showOnlineStatus =
          ((data['privacy'] as Map?)?['showOnlineStatus'] as bool?) ?? true,
      invitePolicy = RoomInvitePolicy.values.byName(
        ((data['privacy'] as Map?)?['allowRoomInvites'] as String? ??
                'EVERYONE')
            .toLowerCase(),
      ),
      hostWentLive =
          ((data['notifications'] as Map?)?['hostWentLive'] as bool?) ?? true,
      roomDirectInvite =
          ((data['notifications'] as Map?)?['roomDirectInvite'] as bool?) ??
          true,
      commentMentions =
          ((data['notifications'] as Map?)?['commentMentions'] as bool?) ??
          true,
      newFollower =
          ((data['notifications'] as Map?)?['newFollower'] as bool?) ?? true,
      privateMessages =
          ((data['notifications'] as Map?)?['privateMessages'] as bool?) ??
          true,
      messageRequests =
          ((data['notifications'] as Map?)?['messageRequests'] as bool?) ??
          true;
  final ThemeMode theme;
  final Locale locale;
  final bool showOnlineStatus,
      hostWentLive,
      roomDirectInvite,
      commentMentions,
      newFollower,
      privateMessages,
      messageRequests;
  final RoomInvitePolicy invitePolicy;
  final String? etag;
}

final accountPreferencesProvider =
    AsyncNotifierProvider.autoDispose<
      AccountPreferenceController,
      AccountPreferences
    >(AccountPreferenceController.new, retry: (_, _) => null);

class AccountPreferenceController extends AsyncNotifier<AccountPreferences> {
  late PreferencesApi api;
  bool _saving = false;
  @override
  Future<AccountPreferences> build() async {
    api = PreferencesApi(ref.watch(userClientProvider));
    final result = await api.preferences();
    return AccountPreferences.fromJson(
      result.data as Map<String, dynamic>,
      result.etag,
    );
  }

  Future<void> savePreferences({
    ThemeMode? theme,
    String? language,
    bool? showOnlineStatus,
    RoomInvitePolicy? invitePolicy,
    String? notification,
    bool? enabled,
  }) async {
    if (_saving) return;
    _saving = true;
    try {
      final result = await api.update({
        if (theme != null) 'theme': theme.name.toUpperCase(),
        'uiLanguage': ?language,
        if (showOnlineStatus != null || invitePolicy != null)
          'privacy': {
            'showOnlineStatus': ?showOnlineStatus,
            'allowRoomInvites': ?invitePolicy?.name.toUpperCase(),
          },
        if (notification != null && enabled != null)
          'notifications': {notification: enabled},
      });
      if (ref.mounted) {
        state = AsyncData(
          AccountPreferences.fromJson(
            result.data as Map<String, dynamic>,
            result.etag,
          ),
        );
      }
    } catch (_) {
      if (ref.mounted) ref.invalidateSelf();
      rethrow;
    } finally {
      _saving = false;
    }
  }

  Future<void> resetPreferences() async {
    if (_saving) return;
    _saving = true;
    try {
      final result = await api.reset();
      if (ref.mounted) {
        state = AsyncData(
          AccountPreferences.fromJson(
            result.data as Map<String, dynamic>,
            result.etag,
          ),
        );
      }
    } catch (_) {
      if (ref.mounted) ref.invalidateSelf();
      rethrow;
    } finally {
      _saving = false;
    }
  }
}
