import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/settings/data/preferences_api.dart';

enum RoomInvitePolicy { everyone, following, nobody }

enum MessagingPreference {
  noOne('OFF'),
  mutualFollowers('MUTUALS'),
  everyone('ALLOW_REQUESTS');

  const MessagingPreference(this.code);
  final String code;
}

typedef QuietHours = ({TimeOfDay start, TimeOfDay end, String timezone});

QuietHours? _parseQuietHours(Object? json) {
  if (json is! Map) return null;
  final start = _parseTime(json['start']);
  final end = _parseTime(json['end']);
  final timezone = json['timezone'];
  if (start == null || end == null || timezone is! String || timezone.isEmpty) {
    return null;
  }
  return (start: start, end: end, timezone: timezone);
}

TimeOfDay? _parseTime(Object? input) {
  if (input is! String) return null;
  final match = RegExp(r'^([0-9]{2}):([0-9]{2})(?::[0-9]{2}(?:\.[0-9]+)?)?$')
      .firstMatch(input);
  if (match == null) return null;
  final hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  return hour < 24 && minute < 60
      ? TimeOfDay(hour: hour, minute: minute)
      : null;
}

String _wireTime(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

class AccountPreferences {
  AccountPreferences.fromJson(Map<String, dynamic> data, this.etag)
    : theme = ThemeMode.values.byName((data['theme'] as String).toLowerCase()),
      locale = Locale(data['uiLanguage'] as String),
      quietHours = _parseQuietHours(
        (data['notifications'] as Map?)?['quietHours'],
      ),
      messagingPreference = MessagingPreference.values
          .where(
            (choice) =>
                choice.code ==
                (data['privacy'] as Map?)?['messagingContactPolicy'],
          )
          .firstOrNull,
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
  final QuietHours? quietHours;
  final bool showOnlineStatus,
      hostWentLive,
      roomDirectInvite,
      commentMentions,
      newFollower,
      privateMessages,
      messageRequests;
  final RoomInvitePolicy invitePolicy;
  final MessagingPreference? messagingPreference;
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
    MessagingPreference? messagingPreference,
    String? notification,
    bool? enabled,
  }) => _update({
    if (theme != null) 'theme': theme.name.toUpperCase(),
    'uiLanguage': ?language,
    if (showOnlineStatus != null ||
        invitePolicy != null ||
        messagingPreference != null)
      'privacy': {
        'showOnlineStatus': ?showOnlineStatus,
        'allowRoomInvites': ?invitePolicy?.name.toUpperCase(),
        'messagingContactPolicy': ?messagingPreference?.code,
      },
    if (notification != null && enabled != null)
      'notifications': {notification: enabled},
  });

  Future<void> saveQuietHours(QuietHours? value) => _update({
    'notifications': {
      'quietHours': value == null
          ? null
          : {
              'start': _wireTime(value.start),
              'end': _wireTime(value.end),
              'timezone': value.timezone,
            },
    },
  });

  Future<void> _update(Map<String, Object?> changes) async {
    if (_saving) return;
    _saving = true;
    try {
      final result = await api.update(changes);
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
