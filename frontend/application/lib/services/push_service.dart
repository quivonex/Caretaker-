import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../l10n/tr_text.dart';
import '../config/app_config.dart';
import 'app_services.dart';

/// Runs when a push arrives while the app is closed (Android / iOS).
/// The system already shows the notification, so nothing else is needed.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {}

/// Notifications in the phone's notification bar.
///
/// 1. Firebase Cloud Messaging: the server pushes every new notification.
///    While the app is open Android does not show FCM messages itself, so
///    they are shown here with flutter_local_notifications.
/// 2. Fallback when the server has no Firebase key (or this phone has no
///    Google services): while the app runs it checks for new unread
///    notifications every 30 seconds and shows them in the notification bar.
class PushService {
  PushService._();

  /// Android notification channel; the server sends pushes to the same id.
  static const String channelId = 'caretaker_alerts';
  static const String _channelName = 'Caretaker alerts';

  /// Set by RoleApp so a tapped notification can open the Notifications page.
  static GlobalKey<NavigatorState>? navigator;

  /// Used to show a banner when a push arrives while the app is open (web).
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  static bool _localReady = false;

  static AppServices? _services;
  static String? _token;
  static bool _listening = false;

  static Timer? _poll;
  static final Set<int> _seen = <int>{};
  static int _nextLocalId = 1;

  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get _platform {
    if (kIsWeb) return 'WEB';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';
  }

  /// Call once at start-up (main), before runApp.
  static Future<void> init() async {
    if (!_isMobile || _localReady) return;
    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (_) => _openNotifications(),
      );
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        channelId,
        _channelName,
        description: 'Care requests, jobs, payments and complaints',
        importance: Importance.high,
      ));
      _localReady = true;

      // App opened by tapping one of our notifications.
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        Future<void>.delayed(const Duration(seconds: 1), _openNotifications);
      }
    } catch (error) {
      debugPrint('Local notifications not available: $error');
    }
  }

  /// Call after the user is signed in.
  static Future<void> register(AppServices services) async {
    _services = services;
    await _askPermission();
    var pushEnabled = false;
    try {
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus != AuthorizationStatus.denied) {
        if (!kIsWeb) {
          // iOS: show pushes as banners also while the app is open.
          await messaging.setForegroundNotificationPresentationOptions(
              alert: true, badge: true, sound: true);
        }
        final token = await messaging.getToken(
          vapidKey: kIsWeb && AppConfig.firebaseVapidKey.isNotEmpty
              ? AppConfig.firebaseVapidKey
              : null,
        );
        if (token != null) {
          _token = token;
          pushEnabled =
              await services.notifications.registerDeviceForPush(token, _platform);
          _listen();
        }
      }
    } catch (error) {
      // Push is optional: the app keeps working without it.
      debugPrint('Push notifications not available: $error');
    }
    if (!pushEnabled && _isMobile) _startPolling();
  }

  /// Call before signing out, while the login token is still valid.
  static Future<void> unregister(AppServices services) async {
    final token = _token;
    _services = null;
    _token = null;
    _stopPolling();
    if (token == null) return;
    try {
      await services.notifications.unregisterDevice(token);
    } catch (_) {}
  }

  static Future<void> _askPermission() async {
    if (!_localReady) return;
    try {
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _local
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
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

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((_) => _openNotifications());
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) _openNotifications();
    });
  }

  static void _onForegroundMessage(RemoteMessage message) {
    final title = message.notification?.title ?? 'New notification';
    final body = message.notification?.body ?? '';
    final id = int.tryParse(message.data['notification_id']?.toString() ?? '');
    if (id != null) _seen.add(id);
    if (_isMobile && _localReady) {
      // iOS already shows it (presentation options above).
      if (defaultTargetPlatform == TargetPlatform.android) _show(title, body);
    } else {
      _showBanner(title, body);
    }
  }

  static Future<void> _show(String title, String body, {int? id}) async {
    if (!_localReady) return;
    try {
      await _local.show(
        id: id ?? _nextLocalId++,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            _channelName,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(''),
          ),
          iOS: DarwinNotificationDetails(
              presentAlert: true, presentBadge: true, presentSound: true),
        ),
        payload: 'notifications',
      );
    } catch (error) {
      debugPrint('Could not show notification: $error');
    }
  }

  // ---------- fallback: check for new notifications ----------

  static void _startPolling() {
    _stopPolling();
    _seen.clear();
    _check(first: true);
    _poll = Timer.periodic(const Duration(seconds: 30), (_) => _check());
  }

  static void _stopPolling() {
    _poll?.cancel();
    _poll = null;
  }

  static Future<void> _check({bool first = false}) async {
    final services = _services;
    if (services == null) return;
    try {
      final unread = await services.notifications.unread();
      for (final n in unread) {
        if (_seen.add(n.id) && !first) {
          // Use the record id so the same notification never shows twice.
          await _show(n.title, n.message, id: n.id);
        }
      }
    } catch (_) {
      // Offline or signed out: try again on the next tick.
    }
  }

  static void _showBanner(String title, String body) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(body.isEmpty ? title : '$title\n$body'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(label: tr('View'), onPressed: _openNotifications),
      ));
  }

  static void _openNotifications() {
    if (_services == null) return; // signed out
    navigator?.currentState?.pushNamed('/notifications');
  }
}
