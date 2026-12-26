import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordbloom/features/premium/debug_membership_store.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = EntitlementService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service.debugSetPro(false);
  });

  tearDown(() {
    service.debugSetPro(false);
  });

  test('initialization defaults to Free', () async {
    await service.initializeDebugMembership();

    expect(service.isPro, isFalse);
  });

  test('initialization restores stored Pro membership', () async {
    await DebugMembershipStore.save(true);

    await service.initializeDebugMembership();

    expect(service.isPro, isTrue);
    expect(service.hasUnlimitedPractice, isTrue);
    expect(service.hasCustomWordRotation, isTrue);
  });

  test('persistent upgrade updates storage and permissions', () async {
    final success = await service.setPersistentDebugMembership(true);

    expect(success, isTrue);
    expect(service.isPro, isTrue);
    expect(await DebugMembershipStore.load(), isTrue);
    expect(service.isUpdatingDebugMembership, isFalse);
  });

  test('persistent downgrade removes premium permissions', () async {
    await service.setPersistentDebugMembership(true);
    await service.setPersistentDebugMembership(false);

    expect(service.isPro, isFalse);
    expect(service.hasUnlimitedPractice, isFalse);
    expect(service.hasCustomWordRotation, isFalse);
    expect(await DebugMembershipStore.load(), isFalse);
  });

  test('membership can be restored after memory reset', () async {
    await service.setPersistentDebugMembership(true);

    service.debugSetPro(false);

    expect(service.isPro, isFalse);

    await service.initializeDebugMembership();

    expect(service.isPro, isTrue);
  });

  test('concurrent membership updates are rejected', () async {
    final first = service.setPersistentDebugMembership(true);

    expect(service.isUpdatingDebugMembership, isTrue);

    final second = await service.setPersistentDebugMembership(false);

    expect(second, isFalse);
    expect(await first, isTrue);
    expect(service.isPro, isTrue);
    expect(service.isUpdatingDebugMembership, isFalse);
  });

  test('saved rotation frequency cannot restore Pro membership', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_word_rotation_hours': 3,
    });

    await service.initializeDebugMembership();

    expect(service.isPro, isFalse);
    expect(service.hasCustomWordRotation, isFalse);
  });
}
