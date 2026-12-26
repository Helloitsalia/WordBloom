import 'package:flutter/foundation.dart';

import 'word_rotation_service.dart';

class WordRotationClock {
  WordRotationClock._();

  static final ValueNotifier<int> _slot = ValueNotifier<int>(
    WordRotationService.slotNumber(interval: WordRotationInterval.hours3),
  );

  static ValueListenable<int> get changes => _slot;

  static bool checkForChange({DateTime? date}) {
    final currentSlot = WordRotationService.slotNumber(
      interval: WordRotationInterval.hours3,
      date: date,
    );

    if (_slot.value == currentSlot) {
      return false;
    }

    _slot.value = currentSlot;
    return true;
  }
}
