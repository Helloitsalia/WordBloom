import 'package:flutter/foundation.dart';

import 'daily_word_service.dart';

class CalendarDayService {
  CalendarDayService._();

  static final ValueNotifier<int> _day = ValueNotifier<int>(
    DailyWordService.dayNumber(),
  );

  static ValueListenable<int> get changes => _day;

  static bool checkForChange({DateTime? date}) {
    final currentDay = DailyWordService.dayNumber(date: date);

    if (_day.value == currentDay) {
      return false;
    }

    _day.value = currentDay;
    return true;
  }
}
