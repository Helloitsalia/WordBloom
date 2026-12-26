import '../../features/premium/debug_membership_store.dart';
import 'word_rotation_preferences.dart';
import 'word_rotation_service.dart';

class WordRotationResolver {
  WordRotationResolver._();

  static Future<WordRotationInterval> loadEffective() async {
    final isPro = await DebugMembershipStore.load();

    return WordRotationPreferences.loadEffective(isPro: isPro);
  }
}
