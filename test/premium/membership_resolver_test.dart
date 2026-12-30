import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordbloom/features/premium/debug_membership_store.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';
import 'package:wordbloom/features/premium/membership_resolver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final entitlement = EntitlementService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    entitlement.debugSetPro(false);
  });

  tearDown(() {
    entitlement.debugSetPro(false);
  });

  test('missing membership defaults to Free', () async {
    expect(await MembershipResolver.loadIsPro(), isFalse);
  });

  test('persisted Pro membership is recognized', () async {
    await DebugMembershipStore.save(true);

    expect(await MembershipResolver.loadIsPro(), isTrue);
  });

  test('persisted downgrade removes Pro access', () async {
    await DebugMembershipStore.save(true);

    expect(await MembershipResolver.loadIsPro(), isTrue);

    await DebugMembershipStore.save(false);

    expect(await MembershipResolver.loadIsPro(), isFalse);
  });

  test('in-memory membership cannot unlock persisted access', () async {
    entitlement.debugSetPro(true);

    expect(entitlement.isPro, isTrue);

    expect(await MembershipResolver.loadIsPro(), isFalse);
  });

  test('invalid membership data cannot unlock Pro', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_debug_pro_membership': 'invalid',
    });

    expect(await MembershipResolver.loadIsPro(), isFalse);
  });
}
