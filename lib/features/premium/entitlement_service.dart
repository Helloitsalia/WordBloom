import 'package:flutter/foundation.dart';

import 'debug_membership_store.dart';
import 'membership_resolver.dart';

enum MembershipTier { free, pro }

class EntitlementService extends ChangeNotifier {
  EntitlementService._();

  static final EntitlementService instance = EntitlementService._();

  MembershipTier _tier = MembershipTier.free;

  MembershipTier get tier => _tier;

  bool get isPro => _tier == MembershipTier.pro;

  bool get hasUnlimitedPractice => isPro;

  bool get hasPremiumThemes => isPro;

  bool get hasCustomWordRotation => isPro;

  bool get canUseRewardedAds => !isPro;

  bool get isAdFree => isPro;

  bool _updatingDebugMembership = false;

  bool get isUpdatingDebugMembership => _updatingDebugMembership;

  Future<void> initializeDebugMembership() async {
    if (!kDebugMode) return;

    try {
      final enabled = await MembershipResolver.loadIsPro();
      debugSetPro(enabled);
    } catch (error) {
      debugSetPro(false);
      debugPrint('Debug membership initialization failed: $error');
    }
  }

  Future<bool> setPersistentDebugMembership(bool enabled) async {
    if (!kDebugMode || _updatingDebugMembership) {
      return false;
    }

    _updatingDebugMembership = true;
    notifyListeners();

    try {
      await DebugMembershipStore.save(enabled);
      return debugSetPro(enabled);
    } finally {
      _updatingDebugMembership = false;
      notifyListeners();
    }
  }

  bool debugSetPro(bool enabled) {
    if (!kDebugMode) return false;

    final nextTier = enabled ? MembershipTier.pro : MembershipTier.free;

    if (_tier == nextTier) return true;

    _tier = nextTier;
    notifyListeners();

    return true;
  }
}
