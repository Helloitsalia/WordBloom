import '../../features/practice/streak_repository.dart';
import 'user_storage_service.dart';

class StreakService {
  static Future<StreakSnapshot> load({DateTime? date}) async {
    await UserStorageService.ensureReady();

    return StreakRepository.instance.load(date: date);
  }

  static Future<int> currentStreak({DateTime? date}) async {
    final snapshot = await load(date: date);

    return snapshot.currentStreak;
  }

  static Future<bool> practicedToday({DateTime? date}) async {
    final snapshot = await load(date: date);

    return snapshot.practicedToday;
  }

  static Future<List<bool>> weeklyActivity({DateTime? date}) async {
    final snapshot = await load(date: date);

    return snapshot.weeklyActivity;
  }
}
