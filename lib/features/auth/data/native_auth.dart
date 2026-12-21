import 'dart:io';

import 'package:auth0_flutter/auth0_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:sadafm_mobile/core/network/service_origin.dart';

class MobileConfiguration {
  const MobileConfiguration(
    this.domain,
    this.clientId,
    this.audience,
    this.userOrigin,
    this.roomOrigin, {
    this.localDevelopment = false,
    this.klipyApiKey = '',
  });
  const MobileConfiguration.environment()
    : this(
        const String.fromEnvironment('AUTH0_DOMAIN'),
        const String.fromEnvironment('AUTH0_NATIVE_CLIENT_ID'),
        const String.fromEnvironment('AUTH0_AUDIENCE'),
        const String.fromEnvironment('USER_API_ORIGIN'),
        const String.fromEnvironment('LIVE_API_ORIGIN'),
        localDevelopment: const bool.fromEnvironment('LOCAL_DEVELOPMENT'),
        klipyApiKey: const String.fromEnvironment('KLIPY_API_KEY'),
      );

  final String domain, clientId, audience, userOrigin, roomOrigin;
  final bool localDevelopment;
  final String klipyApiKey;
  static const scheme = 'com.sadafm.mobile';

  bool get configured {
    bool isOrigin(String value) {
      final uri = Uri.tryParse(value);
      return uri != null &&
          isSupportedServiceOrigin(
            uri,
            allowLocalDevelopmentHttp:
                localDevelopment && Platform.isAndroid && kDebugMode,
          );
    }

    return RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(domain) &&
        clientId.isNotEmpty &&
        audience.isNotEmpty &&
        isOrigin(userOrigin) &&
        isOrigin(roomOrigin);
  }
}

class NativeAuth {
  NativeAuth(this.config)
    : _auth = Auth0(config.domain, config.clientId, useDPoP: true);
  final MobileConfiguration config;
  final Auth0 _auth;

  Future<String?> restore() async {
    if (!await _auth.credentialsManager.hasValidCredentials()) return null;
    final credentials = await _auth.credentialsManager.credentials();
    if (!_isDpopToken(credentials)) {
      await _auth.credentialsManager.clearCredentials();
      await _auth.clearDPoPKey();
      return null;
    }
    return credentials.user.sub;
  }

  Future<String> signIn({bool createAccount = false}) async {
    final credentials = await _auth
        .webAuthentication(scheme: MobileConfiguration.scheme)
        .login(
          audience: config.audience,
          scopes: {'openid', 'offline_access'},
          parameters: createAccount
              ? const {'screen_hint': 'signup', 'prompt': 'login'}
              : const {},
        );
    if (!_isDpopToken(credentials)) {
      await _auth.credentialsManager.clearCredentials();
      await _auth.clearDPoPKey();
      throw StateError('Auth0 did not issue a DPoP-bound access token');
    }
    return credentials.user.sub;
  }

  Future<String> token(String subject) async {
    final credentials = await _auth.credentialsManager.credentials();
    if (credentials.user.sub != subject) throw StateError('Account changed');
    if (!_isDpopToken(credentials)) {
      throw StateError('A DPoP-bound account session is required');
    }
    return credentials.accessToken;
  }

  Future<Map<String, String>> requestHeaders(
    String subject,
    Uri uri,
    String method,
  ) async {
    final credentials = await _auth.credentialsManager.credentials();
    if (credentials.user.sub != subject) throw StateError('Account changed');
    if (!_isDpopToken(credentials)) {
      throw StateError('A DPoP-bound account session is required');
    }
    return _auth.getDPoPHeaders(
      url: uri.toString(),
      method: method.toUpperCase(),
      accessToken: credentials.accessToken,
      tokenType: credentials.tokenType,
    );
  }

  Future<void> signOut() async {
    try {
      await _auth
          .webAuthentication(scheme: MobileConfiguration.scheme)
          .logout();
    } finally {
      await _auth.credentialsManager.clearCredentials();
      await _auth.clearDPoPKey();
    }
  }

  bool _isDpopToken(Credentials credentials) =>
      credentials.tokenType.toLowerCase() == 'dpop';
}
