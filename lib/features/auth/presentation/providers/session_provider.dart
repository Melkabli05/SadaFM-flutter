import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/data/native_auth.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/push_registration.dart';

final configurationProvider = Provider(
  (ref) => const MobileConfiguration.environment(),
);
final nativeAuthProvider = Provider(
  (ref) => NativeAuth(ref.watch(configurationProvider)),
);
final sessionProvider = AsyncNotifierProvider<AccountSession, String?>(
  AccountSession.new,
  retry: (_, _) => null,
);

class AccountSession extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    if (!ref.watch(configurationProvider).configured) return null;
    return ref.watch(nativeAuthProvider).restore();
  }

  Future<void> signIn({bool createAccount = false}) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(nativeAuthProvider).signIn(createAccount: createAccount),
    );
  }

  bool _signingOut = false;

  Future<bool> signOut({bool accountDeleted = false}) async {
    if (state.isLoading || _signingOut) return false;
    _signingOut = true;
    try {
      try {
        await ref
            .read(pushRegistrationProvider)
            .beforeSignOut(accountDeleted: accountDeleted);
      } catch (_) {
        // Deletion is already confirmed by the service; never keep a deleted
        // identity signed in because local device cleanup could not finish.
        if (!accountDeleted) rethrow;
      }
      state = const AsyncLoading();
      state = await AsyncValue.guard(() async {
        await ref.read(nativeAuthProvider).signOut();
        return null;
      });
      return true;
    } finally {
      _signingOut = false;
    }
  }
}

final userClientProvider = Provider(
  (ref) => _client(ref, ref.watch(configurationProvider).userOrigin),
);
final roomClientProvider = Provider(
  (ref) => _client(ref, ref.watch(configurationProvider).roomOrigin),
);

ApiClient _client(Ref ref, String origin) {
  final subject = ref.watch(sessionProvider).requireValue;
  if (subject == null) throw StateError('Sign in required');
  final auth = ref.watch(nativeAuthProvider);
  final config = ref.watch(configurationProvider);
  final transport = http.Client();
  ref.onDispose(transport.close);
  return ApiClient(
    origin: Uri.parse(origin),
    client: transport,
    accessToken: () => auth.token(subject),
    requestHeaders: (uri, method) => auth.requestHeaders(subject, uri, method),
    allowLocalDevelopmentHttp:
        config.localDevelopment && Platform.isAndroid && kDebugMode,
  );
}
