import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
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

typedef ActivityPreferences = ({
  bool personalizationEnabled,
  List<String> preferredCategories,
});

ActivityPreferences? _parseActivityPreferences(Object? input) {
  if (input is! Map ||
      input['personalizationEnabled'] is! bool ||
      input['preferredCategories'] is! List) {
    return null;
  }
  return (
    personalizationEnabled: input['personalizationEnabled'] as bool,
    preferredCategories: List.unmodifiable(
      (input['preferredCategories'] as List).whereType<String>().toSet(),
    ),
  );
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
      roomLanguages = switch (data['roomLanguages']) {
        final List values => List.unmodifiable(values.whereType<String>()),
        _ => null,
      },
      engagement = _parseActivityPreferences(data['engagement']),
      stageHandRaiseSound = _boolSetting(data, 'stageHandRaiseSound'),
      stageHandRaiseVibration = _boolSetting(data, 'stageHandRaiseVibration'),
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
      showReadReceipts = (data['privacy'] as Map?)?['showReadReceipts'] is bool
          ? (data['privacy'] as Map)['showReadReceipts'] as bool
          : null,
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
      commentReply =
          ((data['notifications'] as Map?)?['commentReply'] as bool?) ??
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
  // Null means the server did not advertise this shared preference.
  final List<String>? roomLanguages;
  final QuietHours? quietHours;
  final ActivityPreferences? engagement;
  final bool? stageHandRaiseSound, stageHandRaiseVibration;

  static bool? _boolSetting(Map<String, dynamic> data, String key) {
    final value = (data['notifications'] as Map?)?[key];
    return value is bool ? value : null;
  }

  final bool showOnlineStatus,
      hostWentLive,
      roomDirectInvite,
      commentMentions,
      commentReply,
      newFollower,
      privateMessages,
      messageRequests;
  final RoomInvitePolicy invitePolicy;
  final MessagingPreference? messagingPreference;
  final bool? showReadReceipts;
  final String? etag;
}

final accountPreferencesProvider =
    AsyncNotifierProvider.autoDispose<
      AccountPreferenceController,
      AccountPreferences
    >(AccountPreferenceController.new, retry: (_, _) => null);

final preferredActivityTopicsProvider = Provider.autoDispose<List<String>>((
  ref,
) {
  final engagement = ref
      .watch(accountPreferencesProvider)
      .asData
      ?.value
      .engagement;
  return engagement?.personalizationEnabled == true
      ? engagement!.preferredCategories
      : const [];
});

final _receiptWritesProvider = NotifierProvider<_ReceiptWrites, int>(
  _ReceiptWrites.new,
);

// Keep the saved appearance/language visible while a privacy write is pending.
class _ReceiptWrites extends Notifier<int> {
  @override
  int build() => 0;

  void start() => state++;
  void finish() {
    if (ref.mounted) state--;
  }
}

final readReceiptSharingProvider = Provider.autoDispose<bool>((ref) {
  final writing = ref.watch(_receiptWritesProvider) > 0;
  final value = ref.watch(accountPreferencesProvider);
  return !writing &&
      !value.isLoading &&
      value.asData?.value.showReadReceipts == true;
});

class AccountPreferenceController extends AsyncNotifier<AccountPreferences> {
  late PreferencesApi api;
  Completer<void>? _write;
  int _roomLanguageRevision = 0;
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
    bool? showReadReceipts,
    RoomInvitePolicy? invitePolicy,
    MessagingPreference? messagingPreference,
    String? notification,
    bool? enabled,
    bool? personalizeActivities,
    List<String>? preferredActivityTopics,
  }) => _update({
    if (theme != null) 'theme': theme.name.toUpperCase(),
    'uiLanguage': ?language,
    if (showOnlineStatus != null ||
        showReadReceipts != null ||
        invitePolicy != null ||
        messagingPreference != null)
      'privacy': {
        'showOnlineStatus': ?showOnlineStatus,
        'showReadReceipts': ?showReadReceipts,
        'allowRoomInvites': ?invitePolicy?.name.toUpperCase(),
        'messagingContactPolicy': ?messagingPreference?.code,
      },
    if (personalizeActivities != null || preferredActivityTopics != null)
      'engagement': {
        'personalizationEnabled': ?personalizeActivities,
        'preferredCategories': ?preferredActivityTopics,
      },
    if (notification != null && enabled != null)
      'notifications': {notification: enabled},
  }, receiptWrite: showReadReceipts != null);

  /// Sync one discovery filter, without writing unrelated preferences or
  /// losing the last selection when someone picks languages in quick succession.
  Future<void> saveRoomLanguage(String? language) async {
    final target = api;
    final revision = ++_roomLanguageRevision;
    var pending = _write;
    while (pending != null) {
      await pending.future;
      if (!ref.mounted ||
          !identical(api.http, target.http) ||
          revision != _roomLanguageRevision) {
        return;
      }
      pending = _write;
    }
    final saved = state.asData?.value.roomLanguages;
    if (saved == null ||
        (language == null
            ? saved.isEmpty
            : saved.length == 1 && saved.single == language)) {
      return;
    }
    await _update({
      'roomLanguages': [?language],
    }, reloadOnError: false);
  }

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

  Future<void> _update(
    Map<String, Object?> changes, {
    bool receiptWrite = false,
    bool reloadOnError = true,
  }) => _writePreference(
    (target) => target.update(changes),
    receiptWrite: receiptWrite,
    reloadOnError: reloadOnError,
  );

  Future<void> resetPreferences() =>
      _writePreference((target) => target.reset(), receiptWrite: true);

  Future<void> _writePreference(
    Future<ApiResponse> Function(PreferencesApi) request, {
    required bool receiptWrite,
    bool reloadOnError = true,
  }) async {
    final target = api;
    final receiptWrites = receiptWrite
        ? ref.read(_receiptWritesProvider.notifier)
        : null;
    receiptWrites?.start();
    try {
      var pending = _write;
      while (pending != null) {
        await pending.future;
        if (!ref.mounted || !identical(api.http, target.http)) return;
        pending = _write;
      }
      final write = _write = Completer<void>();
      try {
        final result = await request(target);
        if (ref.mounted && identical(api.http, target.http)) {
          state = AsyncData(
            AccountPreferences.fromJson(
              result.data as Map<String, dynamic>,
              result.etag,
            ),
          );
        }
      } catch (_) {
        if (reloadOnError && ref.mounted && identical(api.http, target.http)) {
          ref.invalidateSelf();
        }
        rethrow;
      } finally {
        _write = null;
        write.complete();
      }
    } finally {
      receiptWrites?.finish();
    }
  }
}
