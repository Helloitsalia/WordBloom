import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/data/services/word_rotation_clock.dart';
import 'package:wordbloom/data/services/word_rotation_service.dart';

void main() {
  setUp(() {
    WordRotationClock.checkForChange(date: DateTime(2026, 12, 26));
  });

  tearDown(() {
    WordRotationClock.checkForChange();
  });

  test('unchanged slot does not trigger a refresh', () {
    expect(
      WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 2, 59)),
      isFalse,
    );
  });

  test('three-hour boundary triggers a refresh', () {
    expect(
      WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 3)),
      isTrue,
    );
  });

  test('all eight daily slots are detected', () {
    for (var hour = 3; hour < 24; hour += 3) {
      expect(
        WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, hour)),
        isTrue,
      );
    }
  });

  test('midnight triggers a new slot', () {
    WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 23, 59));

    expect(
      WordRotationClock.checkForChange(date: DateTime(2026, 12, 27)),
      isTrue,
    );
  });

  test('resuming after several missed slots uses current slot', () {
    final resumedAt = DateTime(2026, 12, 26, 17, 45);

    expect(WordRotationClock.checkForChange(date: resumedAt), isTrue);

    expect(
      WordRotationClock.changes.value,
      WordRotationService.slotNumber(
        interval: WordRotationInterval.hours3,
        date: resumedAt,
      ),
    );
  });

  test('listeners are notified only when the slot changes', () {
    var notifications = 0;

    void listener() {
      notifications++;
    }

    WordRotationClock.changes.addListener(listener);

    addTearDown(() {
      WordRotationClock.changes.removeListener(listener);
    });

    WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 1));

    expect(notifications, 0);

    WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 3));

    expect(notifications, 1);

    WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 4));

    expect(notifications, 1);
  });

  test('clock moving backwards updates the current slot', () {
    WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 12));

    expect(
      WordRotationClock.checkForChange(date: DateTime(2026, 12, 26, 9)),
      isTrue,
    );
  });
}
