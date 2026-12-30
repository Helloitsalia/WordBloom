import 'package:flutter/foundation.dart';

import 'debug_membership_store.dart';

class MembershipResolver {
  MembershipResolver._();

  static Future<bool> loadIsPro() async {
    if (kDebugMode) {
      return DebugMembershipStore.load();
    }

    // Production membership requires verified store purchases.
    return false;
  }
}
