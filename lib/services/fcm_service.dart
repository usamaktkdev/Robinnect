import 'package:firebase_messaging/firebase_messaging.dart';

class FCMService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Get the device token
  Future<String?> getToken() async {
    return await _messaging.getToken();
  }

  // Request notification permissions
  Future<void> requestPermission() async {
    await _messaging.requestPermission();
  }

  // Listen for foreground messages
  void listenForegroundMessages() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("📩 Foreground message: ${message.notification?.title}");
    });
  }

  // Listen for background/tapped notifications
  void listenBackgroundMessages() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("📩 Notification tapped: ${message.notification?.title}");
    });
  }
}

// refactored block

// whatsapp clone feature

// auth bug fix

// padding tweak
