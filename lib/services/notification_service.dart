import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  print('Background notification received: ${message.messageId}');
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'Important application notifications',
    importance: Importance.high,
  );

  static Future<void> initialize() async {
    // Request notification permissions.
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print('Permission status: ${settings.authorizationStatus}');

    // Initialize local notifications.
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        print('Notification tapped: ${response.payload}');
      },
    );

    // Create Android notification channel.
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    // Display notifications when the app is in foreground.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Foreground notification received');

      RemoteNotification? notification = message.notification;

      if (notification != null) {
        _showNotification(
          notification.title ?? 'Notification',
          notification.body ?? '',
        );
      }
    });

    // Handle notification taps when app is in background.
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('App opened through notification');
    });

    // Handle notification taps when app was terminated.
    RemoteMessage? initialMessage = await _messaging.getInitialMessage();

    if (initialMessage != null) {
      print('App launched from notification');
    }

    // Retrieve FCM token.
    String? token = await _messaging.getToken();

    print('================================');
    print('FCM DEVICE TOKEN:');
    print(token);
    print('================================');

    // Listen for token changes.
    _messaging.onTokenRefresh.listen((newToken) {
      print('New FCM Token: $newToken');
    });
  }

  static Future<void> _showNotification(String title, String body) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          channelDescription: 'Important application notifications',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.show(0, title, body, details);
  }
}
