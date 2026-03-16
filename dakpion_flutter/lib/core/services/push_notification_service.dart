import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class PushNotificationService {
  PushNotificationService._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static Future<void> init() async {
    // Request permission (iOS)
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // Background handler
    FirebaseMessaging.onBackgroundMessage(_backgroundHandler);

    // Foreground handling
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // When user taps notification (app was in background)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Check if app was opened from a terminated state via notification
    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      _handleNotificationTap(initial);
    }
  }

  /// Get FCM device token for registration with backend.
  static Future<String?> getToken() async {
    return await _messaging.getToken();
  }

  /// Listen for token refresh.
  static Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  // Stream that external code can listen to for navigation.
  static final _notificationTapController = _NotificationTapController();

  static Stream<Map<String, dynamic>> get onNotificationTap => _notificationTapController.stream;

  static Future<void> _backgroundHandler(RemoteMessage message) async {
    // Background processing — minimal work here
    debugPrint('BG notification: ${message.messageId}');
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('FG notification: ${message.data}');
    // In-app notification can be shown via an overlay or local notification
  }

  static void _handleNotificationTap(RemoteMessage message) {
    _notificationTapController.add(Map<String, dynamic>.from(message.data));
  }
}

/// Simple broadcast controller without importing dart:async at top level.
class _NotificationTapController {
  final List<void Function(Map<String, dynamic>)> _listeners = [];

  Stream<Map<String, dynamic>> get stream {
    late final StreamController<Map<String, dynamic>> controller;
    controller = StreamController<Map<String, dynamic>>.broadcast(onListen: () {}, onCancel: () {});
    _listeners.add(controller.add);
    return controller.stream;
  }

  void add(Map<String, dynamic> data) {
    for (final listener in _listeners) {
      listener(data);
    }
  }
}
