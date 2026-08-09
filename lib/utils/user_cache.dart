// utils/user_cache.dart (using your existing Hive setup)
import 'package:hive/hive.dart';
import '../models/user_model.dart';

class UserCache {
  static Box? _userCacheBox;

  static Future<void> init() async {
    if (!Hive.isBoxOpen('userCache')) {
      _userCacheBox = await Hive.openBox('userCache');
    } else {
      _userCacheBox = Hive.box('userCache');
    }
  }

  static UserModel? get(String userId) {
    final data = _userCacheBox?.get(userId);
    if (data is Map<String, dynamic>) {
      return UserModel.fromMap(data);
    }
    return null;
  }

  static Future<void> set(String userId, UserModel user) async {
    await _userCacheBox?.put(userId, user.toMap());
  }

  static Future<void> clear() async {
    await _userCacheBox?.clear();
  }
}
// Ensure cache clears on logout

// padding tweak

// UI for chat screen

// whatsapp clone feature
