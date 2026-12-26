import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordbloom/data/services/word_rotation_preferences.dart';
import 'package:wordbloom/data/services/word_rotation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const key = 'wordbloom_word_rotation_hours';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WordRotationPreferences.changes.value = 0;
  });

  test('defaults to 12 hours without a saved preference', () async {
    expect(
      await WordRotationPreferences.loadPreferred(),
      WordRotationInterval.hours12,
    );
  });

  test('Free defaults to 24 hours', () async {
    expect(
      await WordRotationPreferences.loadEffective(isPro: false),
      WordRotationInterval.hours24,
    );
  });

  test('Pro defaults to 12 hours', () async {
    expect(
      await WordRotationPreferences.loadEffective(isPro: true),
      WordRotationInterval.hours12,
    );
  });

  test('saves and reloads every supported interval', () async {
    for (final interval in WordRotationInterval.values) {
      await WordRotationPreferences.savePreferred(interval, isPro: true);

      expect(await WordRotationPreferences.loadPreferred(), interval);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(key), interval.hours);
    }
  });

  test('Free cannot change the preferred interval', () async {
    await expectLater(
      WordRotationPreferences.savePreferred(
        WordRotationInterval.hours3,
        isPro: false,
      ),
      throwsA(isA<StateError>()),
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(key), isFalse);
  });

  test('downgrade preserves the saved Pro preference', () async {
    await WordRotationPreferences.savePreferred(
      WordRotationInterval.hours3,
      isPro: true,
    );

    expect(
      await WordRotationPreferences.loadEffective(isPro: false),
      WordRotationInterval.hours24,
    );

    expect(
      await WordRotationPreferences.loadPreferred(),
      WordRotationInterval.hours3,
    );

    expect(
      await WordRotationPreferences.loadEffective(isPro: true),
      WordRotationInterval.hours3,
    );
  });

  test('unsupported stored interval falls back safely', () async {
    SharedPreferences.setMockInitialValues({key: 7});

    expect(
      await WordRotationPreferences.loadPreferred(),
      WordRotationInterval.hours12,
    );
  });

  test('invalid stored data type falls back safely', () async {
    SharedPreferences.setMockInitialValues({key: 'invalid'});

    expect(
      await WordRotationPreferences.loadPreferred(),
      WordRotationInterval.hours12,
    );
  });

  test('notifies listeners when the preference changes', () async {
    await WordRotationPreferences.savePreferred(
      WordRotationInterval.hours6,
      isPro: true,
    );

    expect(WordRotationPreferences.changes.value, 1);
  });

  test('does not notify for an unchanged preference', () async {
    await WordRotationPreferences.savePreferred(
      WordRotationInterval.hours6,
      isPro: true,
    );

    await WordRotationPreferences.savePreferred(
      WordRotationInterval.hours6,
      isPro: true,
    );

    expect(WordRotationPreferences.changes.value, 1);
  });
}
