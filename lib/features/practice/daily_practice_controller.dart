import 'package:flutter/foundation.dart';

import '../garden/leaf_points_controller.dart';
import '../premium/entitlement_service.dart';
import 'practice_repository.dart';

class DailyPracticeController extends ChangeNotifier {
  DailyPracticeController._() {
    EntitlementService.instance.addListener(_onEntitlementChanged);
  }

  void _onEntitlementChanged() {
    notifyListeners();
  }

  static final DailyPracticeController instance = DailyPracticeController._();

  static const int freeDailyQuestions = PracticeSnapshot.freeDailyQuestions;

  static const int questionsPerReward = PracticeSnapshot.questionsPerReward;

  final PracticeRepository _repository = PracticeRepository.instance;

  bool _isLoaded = false;
  String _date = '';
  int _usedQuestions = 0;
  int _bonusQuestions = 0;

  Future<void> _pendingOperation = Future<void>.value();

  bool get isLoaded => _isLoaded;

  int get usedQuestions => _usedQuestions;
  int get bonusQuestions => _bonusQuestions;

  int get totalAllowance => freeDailyQuestions + _bonusQuestions;

  int get remainingQuestions =>
      (totalAllowance - _usedQuestions).clamp(0, 1000000);

  bool get hasUnlimitedPractice =>
      EntitlementService.instance.hasUnlimitedPractice;

  bool get canPractice => hasUnlimitedPractice || remainingQuestions > 0;

  bool get dailyFreeCompleted => _usedQuestions >= freeDailyQuestions;

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _pendingOperation.then<T>((_) => operation());

    _pendingOperation = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  Future<void> load() {
    return _serialize(() async {
      if (_isLoaded && _date == PracticeRepository.dateKey()) {
        return;
      }

      await _readSnapshot();
    });
  }

  Future<void> refresh() {
    return _serialize(_readSnapshot);
  }

  Future<void> _readSnapshot() async {
    final snapshot = await _repository.loadPractice();

    _applySnapshot(snapshot);
  }

  void _applySnapshot(PracticeSnapshot snapshot) {
    final changed =
        !_isLoaded ||
        _date != snapshot.date ||
        _usedQuestions != snapshot.usedQuestions ||
        _bonusQuestions != snapshot.bonusQuestions;

    _date = snapshot.date;
    _usedQuestions = snapshot.usedQuestions;
    _bonusQuestions = snapshot.bonusQuestions;
    _isLoaded = true;

    if (changed) {
      notifyListeners();
    }
  }

  Future<bool> debugResetDailyQuestions() {
    if (!kDebugMode) {
      return Future.value(false);
    }

    return _serialize(() async {
      try {
        final snapshot = await _repository.debugResetDailyQuestions();

        _applySnapshot(snapshot);

        return true;
      } catch (error) {
        debugPrint('Developer reset failed: $error');
        return false;
      }
    });
  }

  Future<PracticeRedemptionResult> redeemQuestions({
    required String redemptionId,
  }) {
    return _serialize(() async {
      final result = await _repository.redeemQuestions(
        redemptionId: redemptionId,
      );

      await LeafPointsController.instance.refresh();
      await _readSnapshot();

      return result;
    });
  }

  Future<bool> grantRewardedQuestions() {
    return _serialize(() async {
      if (!EntitlementService.instance.canUseRewardedAds) {
        return false;
      }
      try {
        final snapshot = await _repository.grantRewardedQuestions();

        _applySnapshot(snapshot);

        return true;
      } catch (error) {
        debugPrint('Could not save rewarded questions: $error');

        return false;
      }
    });
  }
}
