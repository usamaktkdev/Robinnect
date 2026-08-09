// lib/firebase_options.dart
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'AIzaSyBwXq4WiKIIYffqms6fkWRp_6hko-YyhLE',
      appId: '1:794870204456:android:10fe9ef53f764a85e68d1d',
      messagingSenderId: '794870204456',
      projectId: 'robinnect-44aa6',
      storageBucket: '', // Not used (Blaze not enabled)
      authDomain: '', // Optional
      measurementId: '', // Optional
    );
  }
}

// refactored block
