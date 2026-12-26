import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DebugMembershipStore {
  DebugMembershipStore._();

  static const String _key = 'wordbloom_debug_pro_membership';

  static Future<bool> load() async {
    if (!kDebugMode) {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.reload();

    return prefs.get(_key) == true;
  }

  static Future<void> save(bool enabled) async {
    if (!kDebugMode) {
      throw StateError('Debug membership is unavailable in this build.');
    }

    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setBool(_key, enabled);

    if (!saved) {
      throw StateError('Could not save debug membership.');
    }
  }
}
