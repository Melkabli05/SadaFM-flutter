import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';

typedef PushConsent = ({String accountId, String? token});

/// Platform boundary; the app never infers permission, token or delivery.
abstract interface class PushDevice {
  bool get configured;
  String get platform;
  Future<void> initialize();
  Future<PushConsent?> readConsent();
  Future<void> saveConsent(PushConsent? consent);
  Future<bool> permission({bool request = false});
  Future<String?> token();
  Future<void> deleteToken();
  Stream<String> get tokenChanges;
  Stream<Map<String, dynamic>> get opened;
  Future<Map<String, dynamic>?> initialOpen();
}

class FirebasePushDevice implements PushDevice {
  static const _channel = MethodChannel('sadafm/push_consent');
  static const _project = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _sender = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _androidApp = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const _androidKey = String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const _iosApp = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const _iosKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  String get _app => Platform.isIOS ? _iosApp : _androidApp;
  String get _key => Platform.isIOS ? _iosKey : _androidKey;

  @override
  bool get configured =>
      (Platform.isAndroid || Platform.isIOS) &&
      [
        _project,
        _sender,
        _app,
        _key,
      ].every((v) => v.trim().isNotEmpty && !v.startsWith('YOUR_')) &&
      RegExp(r'^[0-9]+$').hasMatch(_sender) &&
      _app.startsWith('1:$_sender:$platform:');

  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';

  Future<void>? _initializing;

  @override
  Future<void> initialize() async {
    if (!configured) throw StateError('Push is not configured');
    try {
      await (_initializing ??= _initialize());
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    final app = await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: _key,
        appId: _app,
        messagingSenderId: _sender,
        projectId: _project,
        iosBundleId: Platform.isIOS ? 'com.sadafm.mobile' : null,
      ),
    );
    if (app.options.appId != _app || app.options.projectId != _project) {
      throw StateError('Unexpected Firebase application');
    }
    // Keep automatic token creation off, including before sign-in; obtain
    // explicitly on opt-in and foreground reconciliation.
    await FirebaseMessaging.instance.setAutoInitEnabled(false);
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: false,
          badge: false,
          sound: false,
        );
  }

  @override
  Future<PushConsent?> readConsent() async {
    final value = await _channel.invokeMapMethod<String, String>('read');
    final account = value?['accountId'];
    return account == null
        ? null
        : (accountId: account, token: value?['token']);
  }

  @override
  Future<void> saveConsent(PushConsent? consent) => _channel.invokeMethod<void>(
    'write',
    consent == null
        ? null
        : {
            'accountId': consent.accountId,
            if (consent.token != null) 'token': consent.token,
          },
  );

  @override
  Future<bool> permission({bool request = false}) async {
    final settings = request
        ? await FirebaseMessaging.instance.requestPermission()
        : await FirebaseMessaging.instance.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> token() async {
    if (Platform.isIOS &&
        await FirebaseMessaging.instance.getAPNSToken() == null) {
      await _channel.invokeMethod<void>('register');
      // Registration is asynchronous. Bound the initial wait; if APNs is
      // still unavailable the settings row offers a retry, as does resume.
      for (var attempt = 0; attempt < 4; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (await FirebaseMessaging.instance.getAPNSToken() != null) {
          break;
        }
      }
      if (await FirebaseMessaging.instance.getAPNSToken() == null) return null;
    }
    // The audited backend sends to FCM registration tokens, not FIDs.
    // FlutterFire 17.2's newer register()/onRegistered requires a different
    // server target contract; keep the still-supported token API isolated here.
    // ignore: deprecated_member_use
    return FirebaseMessaging.instance.getToken();
  }

  @override
  Future<void> deleteToken() async {
    try {
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } finally {
      await _channel.invokeMethod<void>('clearNotifications');
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenChanges => FirebaseMessaging.instance.onTokenRefresh;

  @override
  Stream<Map<String, dynamic>> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map((message) => message.data);

  @override
  Future<Map<String, dynamic>?> initialOpen() async =>
      (await FirebaseMessaging.instance.getInitialMessage())?.data;
}
