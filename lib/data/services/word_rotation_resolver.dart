import '../../features/premium/membership_resolver.dart';
import 'word_rotation_preferences.dart';
import 'word_rotation_service.dart';

class WordRotationResolver {
  WordRotationResolver._();

  static Future<WordRotationInterval> loadEffective() async {
    final isPro = await MembershipResolver.loadIsPro();

    return WordRotationPreferences.loadEffective(isPro: isPro);
  }
}
