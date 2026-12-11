import 'package:auth0_flutter/auth0_flutter.dart';

class MobileConfiguration {
  const MobileConfiguration(
    this.domain,
    this.clientId,
    this.audience,
    this.userOrigin,
    this.roomOrigin,
  );
  const MobileConfiguration.environment()
    : this(
        const String.fromEnvironment('AUTH0_DOMAIN'),
        const String.fromEnvironment('AUTH0_NATIVE_CLIENT_ID'),
        const String.fromEnvironment('AUTH0_AUDIENCE'),
        const String.fromEnvironment('USER_API_ORIGIN'),
        const String.fromEnvironment('LIVE_API_ORIGIN'),
      );

  final String domain, clientId, audience, userOrigin, roomOrigin;
  static const scheme = 'com.sadafm.mobile';

  bool get configured {
    bool isOrigin(String value) {
      final uri = Uri.tryParse(value);
      return uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty &&
          !uri.hasQuery &&
          !uri.hasFragment &&
          (uri.path.isEmpty || uri.path == '/');
    }

    return RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(domain) &&
        clientId.isNotEmpty &&
        audience.isNotEmpty &&
        isOrigin(userOrigin) &&
        isOrigin(roomOrigin);
  }
}

class NativeAuth {
  NativeAuth(this.config) : _auth = Auth0(config.domain, config.clientId);
  final MobileConfiguration config;
  final Auth0 _auth;

  Future<String?> restore() async {
    if (!await _auth.credentialsManager.hasValidCredentials()) return null;
    return (await _auth.credentialsManager.credentials()).user.sub;
  }

  Future<String> signIn() async {
    final credentials = await _auth
        .webAuthentication(scheme: MobileConfiguration.scheme)
        .login(audience: config.audience, scopes: {'openid', 'offline_access'});
    return credentials.user.sub;
  }

  Future<String> token(String subject) async {
    final credentials = await _auth.credentialsManager.credentials();
    if (credentials.user.sub != subject) throw StateError('Account changed');
    return credentials.accessToken;
  }

  Future<void> signOut() =>
      _auth.webAuthentication(scheme: MobileConfiguration.scheme).logout();
}
