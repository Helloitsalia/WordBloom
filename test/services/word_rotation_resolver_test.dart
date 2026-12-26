import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordbloom/data/services/word_rotation_preferences.dart';
import 'package:wordbloom/data/services/word_rotation_resolver.dart';
import 'package:wordbloom/data/services/word_rotation_service.dart';
import 'package:wordbloom/features/premium/debug_membership_store.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final entitlement = EntitlementService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WordRotationPreferences.changes.value = 0;
    entitlement.debugSetPro(false);
  });

  tearDown(() {
    entitlement.debugSetPro(false);
  });

  test('Free uses 24-hour rotation by default', () async {
    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours24,
    );
  });

  test('Pro uses 12-hour rotation by default', () async {
    await DebugMembershipStore.save(true);

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours12,
    );
  });

  test('Pro respects every supported interval', () async {
    await DebugMembershipStore.save(true);

    for (final interval in WordRotationInterval.values) {
      await WordRotationPreferences.savePreferred(interval, isPro: true);

      expect(await WordRotationResolver.loadEffective(), interval);
    }
  });

  test('Free ignores a saved premium interval', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_word_rotation_hours': 3,
    });

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours24,
    );
  });

  test('downgrade immediately restores daily rotation', () async {
    await entitlement.setPersistentDebugMembership(true);

    await WordRotationPreferences.savePreferred(
      WordRotationInterval.hours3,
      isPro: true,
    );

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours3,
    );

    await entitlement.setPersistentDebugMembership(false);

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours24,
    );
  });

  test('upgrade restores the previous premium preference', () async {
    await entitlement.setPersistentDebugMembership(true);

    await WordRotationPreferences.savePreferred(
      WordRotationInterval.hours6,
      isPro: true,
    );

    await entitlement.setPersistentDebugMembership(false);
    await entitlement.setPersistentDebugMembership(true);

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours6,
    );
  });

  test('resolver does not depend on foreground memory', () async {
    await DebugMembershipStore.save(true);

    expect(entitlement.isPro, isFalse);

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours12,
    );
  });

  test('in-memory Pro alone does not grant background access', () async {
    entitlement.debugSetPro(true);

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours24,
    );
  });

  test('invalid membership cannot unlock custom rotation', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_debug_pro_membership': 'invalid',
      'wordbloom_word_rotation_hours': 3,
    });

    expect(
      await WordRotationResolver.loadEffective(),
      WordRotationInterval.hours24,
    );
  });
}
