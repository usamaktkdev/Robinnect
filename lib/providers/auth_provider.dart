import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final _authService = AuthService();
  final _firestore = FirestoreService();

  UserModel? _user;
  UserModel? get user => _user;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  Future<void> init() async {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser != null) {
      final userModel = await _firestore.getUserModel(fbUser.uid);
      if (userModel != null) {
        _user = userModel;
      }
      await _firestore.updatePresence(fbUser.uid, true);
      notifyListeners();
    }
  }

  Future<bool> signUp(String name, String email, String password) async {
    try {
      final fbUser = await _authService.registerWithEmail(email, password);
      if (fbUser == null) return false;

      final userModel = UserModel(
        uid: fbUser.uid,
        name: name,
        email: email,
        status: 'Hey there! I am using RealtimeChat',
        lastSeen: DateTime.now(),
        blocked: const [],
        isOnline: false,
      );

      await _firestore.saveUser(userModel);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final fbUser = await _authService.loginWithEmail(email, password);
      if (fbUser == null) return false;

      await _firestore.updatePresence(fbUser.uid, true);

      final userModel = await _firestore.getUserModel(fbUser.uid);
      if (userModel != null) {
        _user = userModel;
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      await _authService.resetPassword(email);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await _firestore.updatePresence(uid, false);
    }
    await _authService.signOut();
    _user = null;
    notifyListeners();
  }
}

/// Authentication state manager for the app

// refactored block

// UI for chat screen

// padding tweak

// UI for chat screen
