import 'package:flutter/foundation.dart';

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

  bool debugSetPro(bool enabled) {
    if (!kDebugMode) return false;

    final nextTier = enabled ? MembershipTier.pro : MembershipTier.free;

    if (_tier == nextTier) return true;

    _tier = nextTier;
    notifyListeners();

    return true;
  }
}
