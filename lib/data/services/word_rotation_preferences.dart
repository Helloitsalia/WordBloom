import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'word_rotation_service.dart';

class WordRotationPreferences {
  WordRotationPreferences._();

  static const String _key = 'wordbloom_word_rotation_hours';

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static Future<WordRotationInterval> loadPreferred() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.reload();

    final stored = prefs.get(_key);

    for (final interval in WordRotationInterval.values) {
      if (stored == interval.hours) {
        return interval;
      }
    }

    return WordRotationService.defaultProInterval;
  }

  static Future<WordRotationInterval> loadEffective({
    required bool isPro,
  }) async {
    if (!isPro) {
      return WordRotationService.freeInterval;
    }

    final preferred = await loadPreferred();

    return WordRotationService.effectiveInterval(
      isPro: isPro,
      preferred: preferred,
    );
  }

  static Future<void> savePreferred(
    WordRotationInterval interval, {
    required bool isPro,
  }) async {
    if (!isPro) {
      throw StateError('Custom word rotation requires Pro membership.');
    }

    final previous = await loadPreferred();

    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setInt(_key, interval.hours);

    if (!saved) {
      throw StateError('Could not save word rotation preference.');
    }

    if (previous != interval) {
      changes.value++;
    }
  }
}
