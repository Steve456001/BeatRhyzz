import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('📩 [FCM] Background message received: ${message.messageId}');
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    debugPrint('🔔 [Notification] Initializing notification service...');
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    debugPrint(
      '✅ [Notification] Permission status: ${settings.authorizationStatus.name}',
    );

    const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotifications.initialize(initSettings);
    debugPrint('🛠️ [Notification] Local notifications initialized');

    const androidChannel = AndroidNotificationChannel(
      'chat_messages',
      'Chat Messages',
      description: 'Notifications for new chat messages',
      importance: Importance.high,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(androidChannel);
    debugPrint('📡 [Notification] Android channel ready: chat_messages');

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    final token = await FirebaseMessaging.instance.getToken();
    debugPrint('🪪 [FCM] Current token: ${token ?? 'null'}');

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint(
        '📨 [FCM] Foreground message: title=${message.notification?.title} id=${message.messageId}',
      );
      final notification = message.notification;
      if (notification == null) {
        debugPrint('⚠️ [FCM] Message has no notification payload');
        return;
      }

      await _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'chat_messages',
            'Chat Messages',
            channelDescription: 'Notifications for new chat messages',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      debugPrint('🎉 [Notification] Local notification displayed successfully');
    });
  }
}
