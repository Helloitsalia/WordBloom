import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';

void main() {
  final service = EntitlementService.instance;

  setUp(() {
    service.debugSetPro(false);
  });

  tearDown(() {
    service.debugSetPro(false);
  });

  test('Free membership is the default', () {
    expect(service.tier, MembershipTier.free);
    expect(service.isPro, isFalse);
  });

  test('Free membership has restricted premium permissions', () {
    expect(service.hasUnlimitedPractice, isFalse);
    expect(service.hasPremiumThemes, isFalse);
    expect(service.hasCustomWordRotation, isFalse);
    expect(service.canUseRewardedAds, isTrue);
    expect(service.isAdFree, isFalse);
  });

  test('Pro membership unlocks premium permissions', () {
    expect(service.debugSetPro(true), isTrue);

    expect(service.tier, MembershipTier.pro);
    expect(service.isPro, isTrue);
    expect(service.hasUnlimitedPractice, isTrue);
    expect(service.hasPremiumThemes, isTrue);
    expect(service.hasCustomWordRotation, isTrue);
    expect(service.canUseRewardedAds, isFalse);
    expect(service.isAdFree, isTrue);
  });

  test('Returning to Free removes premium permissions', () {
    service.debugSetPro(true);
    service.debugSetPro(false);

    expect(service.isPro, isFalse);
    expect(service.hasUnlimitedPractice, isFalse);
    expect(service.hasPremiumThemes, isFalse);
    expect(service.hasCustomWordRotation, isFalse);
    expect(service.canUseRewardedAds, isTrue);
  });

  test('Membership changes notify listeners', () {
    var notifications = 0;

    void listener() {
      notifications++;
    }

    service.addListener(listener);
    addTearDown(() => service.removeListener(listener));

    service.debugSetPro(true);
    expect(notifications, 1);

    service.debugSetPro(false);
    expect(notifications, 2);
  });

  test('Unchanged membership does not notify listeners', () {
    var notifications = 0;

    void listener() {
      notifications++;
    }

    service.addListener(listener);
    addTearDown(() => service.removeListener(listener));

    service.debugSetPro(false);
    expect(notifications, 0);

    service.debugSetPro(true);
    service.debugSetPro(true);

    expect(notifications, 1);
  });
}
