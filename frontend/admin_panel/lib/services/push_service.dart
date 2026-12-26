import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../firebase_options.dart';
import 'app_services.dart';

/// Runs when a push arrives while the app is closed (Android / iOS).
/// The system already shows the notification, so nothing else is needed.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {}

/// Firebase Cloud Messaging: registers this device with the backend
/// after login and shows pushes that arrive while the app is open.
class PushService {
  PushService._();

  /// Set by RoleApp so a tapped notification can open the Notifications page.
  static GlobalKey<NavigatorState>? navigator;

  /// Used to show a banner when a push arrives while the app is open.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static AppServices? _services;
  static String? _token;
  static bool _listening = false;

  static Future<bool>? _initFuture;
  static bool _firebaseReady = false;

  static String get _platform {
    if (kIsWeb) return 'WEB';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';
  }

  /// Starts Firebase in the background with a 10s timeout so that network issues
  /// or blocked domain (e.g. gstatic) do not freeze the UI.
  static Future<bool> initFirebase({Duration timeout = const Duration(seconds: 10)}) {
    _initFuture ??= _doInitFirebase(timeout);
    return _initFuture!;
  }

  static Future<bool> _doInitFirebase(Duration timeout) async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(timeout);
      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      }
      _firebaseReady = true;
      if (_services != null) {
        await register(_services!);
      }
    } catch (error) {
      _firebaseReady = false;
      debugPrint('Firebase not started: $error');
    }
    return _firebaseReady;
  }

  @visibleForTesting
  static void resetForTesting() {
    _initFuture = null;
    _firebaseReady = false;
    _services = null;
    _token = null;
    _listening = false;
  }

  /// Call after the user is signed in.
  static Future<void> register(AppServices services) async {
    _services = services;
    if (_initFuture != null) {
      final ready = await _initFuture!;
      if (!ready) return;
    } else {
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }
      final token = await messaging.getToken(
        vapidKey: kIsWeb && AppConfig.firebaseVapidKey.isNotEmpty
            ? AppConfig.firebaseVapidKey
            : null,
      );
      if (token == null) return;
      _token = token;
      await services.notifications.registerDevice(token, _platform);
      _listen();
    } catch (error) {
      // Push is optional: the app keeps working without it.
      debugPrint('Push notifications not available: $error');
    }
  }

  /// Call before signing out, while the login token is still valid.
  static Future<void> unregister(AppServices services) async {
    final token = _token;
    _services = null;
    _token = null;
    if (token == null) return;
    try {
      await services.notifications.unregisterDevice(token);
    } catch (_) {}
  }

  static void _listen() {
    if (_listening) return;
    _listening = true;

    FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
      _token = token;
      try {
        await _services?.notifications.registerDevice(token, _platform);
      } catch (_) {}
    });

    FirebaseMessaging.onMessage.listen(_showBanner);
    FirebaseMessaging.onMessageOpenedApp.listen((_) => _openNotifications());
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) _openNotifications();
    });
  }

  static void _showBanner(RemoteMessage message) {
    final title = message.notification?.title ?? 'New notification';
    final body = message.notification?.body ?? '';
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(body.isEmpty ? title : '$title\n$body'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(label: 'View', onPressed: _openNotifications),
      ));
  }

  static void _openNotifications() {
    if (_services == null) return; // signed out
    navigator?.currentState?.pushNamed('/notifications');
  }
}

