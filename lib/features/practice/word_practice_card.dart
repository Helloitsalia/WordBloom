import 'package:flutter/foundation.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/home_card_theme.dart';
import '../../data/models/widget_theme.dart';
import '../../data/services/widget_theme_preferences.dart';
import '../../shared/widgets/bloom_mascot.dart';
import '../../data/models/vocabulary_word.dart';
import '../garden/leaf_points_controller.dart';
import '../garden/learning_progress_controller.dart';
import 'daily_practice_controller.dart';
import 'practice_repository.dart';
import '../../data/services/widget_service.dart';

class WordPracticeCard extends StatefulWidget {
  final VocabularyWord word;
  final List<VocabularyWord> allWords;

  const WordPracticeCard({
    super.key,
    required this.word,
    required this.allWords,
  });

  @override
  State<WordPracticeCard> createState() => _WordPracticeCardState();
}

class _WordPracticeCardState extends State<WordPracticeCard> {
  static const int _sessionLimit = 10;

  final LeafPointsController _leaves = LeafPointsController.instance;
  final LearningProgressController _learning =
      LearningProgressController.instance;
  final DailyPracticeController _practice = DailyPracticeController.instance;
  final Random _random = Random();

  final PracticeRepository _repository = PracticeRepository.instance;

  String? _submissionId;
  String? _redemptionId;
  bool _isRedeeming = false;
  String? _redemptionError;

  late VocabularyWord _currentWord;
  late List<String> _options;

  final Set<String> _sessionWords = {};

  String? _selectedAnswer;

  int _questionNumber = 1;
  int _correctAnswers = 0;
  int _incorrectAnswers = 0;
  int _netLeaves = 0;

  bool _hasChecked = false;
  bool _isSubmitting = false;
  bool _wasCorrect = false;
  bool _earnedPoint = false;
  int _lastLeafDelta = 0;
  bool _saveFailed = false;
  bool _sessionComplete = false;
  bool _sessionInitialized = false;
  bool _wasDailyLimited = false;
  bool _isPlanting = false;
  bool _plantSaveFailed = false;

  @override
  void initState() {
    super.initState();

    _practice.addListener(_onPracticeChanged);
    _currentWord = widget.word;
    _generateOptions();
    _initializeSession();
  }

  @override
  void dispose() {
    _practice.removeListener(_onPracticeChanged);
    super.dispose();
  }

  void _onPracticeChanged() {
    if (!mounted || !_sessionInitialized) return;

    setState(() {
      final isDailyLimited =
          !_practice.canPractice &&
          !_hasChecked &&
          !_sessionComplete &&
          _submissionId == null;

      if (_wasDailyLimited && _practice.canPractice) {
        _startSession();
      }

      _wasDailyLimited = isDailyLimited;
    });
  }

  Future<void> _initializeSession() async {
    await Future.wait([_leaves.load(), _practice.load(), _learning.load()]);

    if (!mounted) return;

    setState(() {
      _sessionInitialized = true;
      _wasDailyLimited = !_practice.canPractice;

      if (_practice.canPractice) {
        _startSession();
      }
    });
  }

  void _startSession() {
    _wasDailyLimited = false;
    _sessionWords.clear();
    _questionNumber = 1;
    _correctAnswers = 0;
    _incorrectAnswers = 0;
    _netLeaves = 0;
    _sessionComplete = false;

    _currentWord = _chooseWord(excludeIds: _sessionWords) ?? widget.word;

    _sessionWords.add(_currentWord.id);
    _resetQuestion();
  }

  VocabularyWord? _chooseWord({required Set<String> excludeIds}) {
    final available = widget.allWords
        .where((word) => !excludeIds.contains(word.id))
        .toList();

    if (available.isEmpty) return null;

    // Prioritize words not scored today.

    final repeatUnscored = available
        .where(
          (word) =>
              _learning.isInRepeat(word.id) && !_leaves.hasScoredToday(word.id),
        )
        .toList();

    final otherUnscored = available
        .where(
          (word) =>
              !_learning.isInRepeat(word.id) &&
              !_leaves.hasScoredToday(word.id),
        )
        .toList();

    final repeatScored = available
        .where(
          (word) =>
              _learning.isInRepeat(word.id) && _leaves.hasScoredToday(word.id),
        )
        .toList();

    final candidates = repeatUnscored.isNotEmpty
        ? repeatUnscored
        : otherUnscored.isNotEmpty
        ? otherUnscored
        : repeatScored.isNotEmpty
        ? repeatScored
        : available;

    return candidates[_random.nextInt(candidates.length)];
  }

  void _generateOptions() {
    final correctDefinition = _currentWord.definition;

    final incorrectDefinitions = widget.allWords
        .where(
          (word) =>
              word.id != _currentWord.id &&
              word.definition != correctDefinition,
        )
        .map((word) => word.definition)
        .toSet()
        .toList();

    incorrectDefinitions.shuffle(_random);

    _options = [correctDefinition, ...incorrectDefinitions.take(2)];

    _options.shuffle(_random);
  }

  void _resetQuestion() {
    _submissionId = null;
    _selectedAnswer = null;
    _hasChecked = false;
    _isSubmitting = false;
    _wasCorrect = false;
    _earnedPoint = false;
    _lastLeafDelta = 0;
    _saveFailed = false;
    _isPlanting = false;
    _plantSaveFailed = false;
    _generateOptions();
  }

  Future<void> _checkAnswer() async {
    if (_selectedAnswer == null || _hasChecked || _isSubmitting) {
      return;
    }

    final wordId = _currentWord.id;
    final correct = _selectedAnswer == _currentWord.definition;

    final submissionId = _submissionId ??=
        PracticeRepository.createSubmissionId();

    setState(() {
      _isSubmitting = true;
      _saveFailed = false;
    });

    try {
      final result = await _repository.submitAnswer(
        submissionId: submissionId,
        wordId: wordId,
        isCorrect: correct,
      );

      // Always refresh committed state, even when
      // the practice screen has been closed.
      await Future.wait([
        _practice.refresh(),
        _leaves.refresh(),
        _learning.refresh(),
      ]);

      if (result.accepted) {
        try {
          await WidgetService.updateStreak();
        } catch (error) {
          debugPrint('Could not update streak widget: $error');
        }

        await WidgetService.updateGardenSafely();
      }

      if (!mounted) return;

      if (!result.accepted) {
        setState(() {
          _isSubmitting = false;
          _submissionId = null;
          _wasDailyLimited = !_practice.canPractice;
        });

        return;
      }

      setState(() {
        _isSubmitting = false;
        _hasChecked = true;
        _wasCorrect = result.isCorrect;
        _earnedPoint = result.newlyScored;
        _lastLeafDelta = result.leafDelta;
        _saveFailed = false;

        if (result.isCorrect) {
          _correctAnswers++;
        } else {
          _incorrectAnswers++;
        }

        _netLeaves += result.leafDelta;
      });
    } catch (error) {
      debugPrint('Practice submission failed: $error');

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
        _saveFailed = true;
      });
    }
  }

  Future<void> _plantCurrentWord() async {
    if (!_hasChecked || !_wasCorrect || _isPlanting) return;

    setState(() {
      _isPlanting = true;
      _plantSaveFailed = false;
    });

    final saved = await _learning.plantWord(_currentWord.id);

    if (!mounted) return;

    setState(() {
      _isPlanting = false;
      _plantSaveFailed = !saved;
    });
  }

  void _nextQuestion() {
    if (!_hasChecked) return;

    if (_questionNumber >= _sessionLimit ||
        _sessionWords.length >= widget.allWords.length ||
        !_practice.canPractice) {
      setState(() {
        _sessionComplete = true;
      });
      return;
    }

    final nextWord = _chooseWord(excludeIds: _sessionWords);

    if (nextWord == null) {
      setState(() {
        _sessionComplete = true;
      });
      return;
    }

    setState(() {
      _questionNumber++;
      _currentWord = nextWord;
      _sessionWords.add(nextWord.id);
      _resetQuestion();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<WidgetTheme>(
      valueListenable: WidgetThemePreferences.currentTheme,
      builder: (context, selectedTheme, child) {
        final theme = HomeCardTheme.word(selectedTheme);

        final buttonStyle = ElevatedButton.styleFrom(
          backgroundColor: theme.foreground,
          foregroundColor: theme.background,
          disabledBackgroundColor: theme.foreground.withValues(alpha: 0.12),
          disabledForegroundColor: theme.foreground.withValues(alpha: 0.45),
          elevation: 0,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        );

        return Theme(
          data: Theme.of(context).copyWith(
            elevatedButtonTheme: ElevatedButtonThemeData(style: buttonStyle),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.foreground,
                side: BorderSide(color: theme.foreground),
              ),
            ),
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(HomeCardTheme.padding),
            decoration: theme.decoration,
            child: !_sessionInitialized || !_practice.isLoaded
                ? Center(
                    child: CircularProgressIndicator(color: theme.foreground),
                  )
                : !_practice.canPractice &&
                      !_hasChecked &&
                      !_sessionComplete &&
                      _submissionId == null
                ? _buildDailyLimit(theme)
                : _sessionComplete
                ? _buildSummary(theme)
                : _buildQuestion(theme),
          ),
        );
      },
    );
  }

  Widget _buildQuestion(HomeCardTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _practice.hasUnlimitedPractice
                  ? 'PRO PRACTICE'
                  : _practice.hasUnlimitedPractice
                  ? 'PRO PRACTICE'
                  : 'WORD PRACTICE',
              style: TextStyle(
                color: theme.foreground,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.1,
              ),
            ),
            Text(
              '$_questionNumber / $_sessionLimit',
              style: TextStyle(
                color: theme.foreground,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: _questionNumber / _sessionLimit,
            minHeight: 7,
            backgroundColor: theme.accent.withValues(alpha: 0.25),
            color: theme.accent,
          ),
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What does this word mean?',
                    style: TextStyle(fontSize: 12, color: theme.foreground),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currentWord.word,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: theme.foreground,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            if (theme.mascotId != null) ...[
              const SizedBox(width: 8),
              theme.mascot(56),
            ],
          ],
        ),

        const SizedBox(height: 10),

        ..._options.map((option) {
          final isSelected = _selectedAnswer == option;
          final isCorrectOption =
              _hasChecked && option == _currentWord.definition;
          final isWrongSelection =
              _hasChecked && isSelected && !isCorrectOption;

          final background = isCorrectOption
              ? const Color(0xFFCDE8BC)
              : isWrongSelection
              ? const Color(0xFFF8DFE4)
              : isSelected
              ? Color.alphaBlend(
                  theme.foreground.withValues(alpha: 0.12),
                  theme.background,
                )
              : Color.alphaBlend(
                  theme.foreground.withValues(alpha: 0.04),
                  theme.background,
                );

          final foreground = isCorrectOption
              ? const Color(0xFF365A48)
              : isWrongSelection
              ? const Color(0xFF85465F)
              : theme.foreground;

          final borderColor = isCorrectOption
              ? const Color(0xFF77936D)
              : isWrongSelection
              ? const Color(0xFFC8799C)
              : isSelected
              ? theme.foreground
              : theme.border;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _hasChecked || _isSubmitting || _submissionId != null
                  ? null
                  : () {
                      setState(() {
                        _selectedAnswer = option;
                      });
                    },
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option,
                        style: TextStyle(fontSize: 14, color: foreground),
                      ),
                    ),
                    if (isCorrectOption || isWrongSelection) ...[
                      const SizedBox(width: 8),
                      Icon(
                        isCorrectOption
                            ? Icons.check_circle_outline
                            : Icons.cancel_outlined,
                        size: 20,
                        color: foreground,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 8),

        if (!_hasChecked)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedAnswer == null || _isSubmitting
                  ? null
                  : _checkAnswer,
              child: Text(
                _isSubmitting ? 'Saving answer...' : 'Check my answer',
              ),
            ),
          ),

        if (_saveFailed)
          Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Could not save your result. Please try again.',
              style: TextStyle(color: Colors.red),
            ),
          ),

        if (_hasChecked) ...[
          const SizedBox(height: 8),

          Row(
            children: [
              const BloomMascot(character: MascotCharacter.leaf, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _wasCorrect
                      ? (_lastLeafDelta > 0
                            ? 'Correct! +1 leaf!'
                            : 'Correct! Already scored today.')
                      : (!_earnedPoint
                            ? 'Not quite! Already scored today.'
                            : _lastLeafDelta < 0
                            ? 'Not quite! -1 leaf'
                            : 'Not quite! No leaves lost.'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: theme.foreground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_wasCorrect) ...[
            // Correct answer: offer Garden or Repeat.
            if (_learning.isPlanted(_currentWord.id))
              Row(
                children: [
                  Icon(Icons.check_circle, color: theme.foreground),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Planted in your Garden!',
                      style: TextStyle(
                        color: theme.foreground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isPlanting ? null : _plantCurrentWord,
                      icon: const Icon(Icons.spa_outlined, size: 18),
                      label: Text(
                        _isPlanting ? 'Planting...' : 'Add to Garden',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _learning.isInRepeat(_currentWord.id)
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          color: _learning.isInRepeat(_currentWord.id)
                              ? theme.foreground
                              : Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _learning.isInRepeat(_currentWord.id)
                                ? 'In Repeat'
                                : 'Repeat save failed',
                            style: TextStyle(
                              color: theme.foreground,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

            if (_plantSaveFailed)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Could not save this word. Please try again.',
                  style: TextStyle(color: Colors.red),
                ),
              ),
          ] else ...[
            // Incorrect answer: Repeat is automatic.
            Row(
              children: [
                Icon(
                  _learning.isInRepeat(_currentWord.id)
                      ? Icons.check_circle_outline
                      : Icons.error_outline,
                  color: _learning.isInRepeat(_currentWord.id)
                      ? theme.foreground
                      : Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _learning.isInRepeat(_currentWord.id)
                        ? 'Added to Repeat — keep practicing!'
                        : 'Could not add to Repeat',

                    style: TextStyle(
                      color: theme.foreground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isPlanting ? null : _nextQuestion,
              icon: const Icon(Icons.arrow_forward),
              label: Text(
                _questionNumber >= _sessionLimit || !_practice.canPractice
                    ? 'See my results'
                    : 'Next question',
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _redeemQuestions() async {
    if (_isRedeeming || _practice.canPractice) return;

    if (_redemptionId == null &&
        _leaves.balance < PracticeRepository.redemptionCost) {
      return;
    }

    final redemptionId = _redemptionId ??=
        PracticeRepository.createRedemptionId();

    setState(() {
      _isRedeeming = true;
      _redemptionError = null;
    });

    try {
      final result = await _practice.redeemQuestions(
        redemptionId: redemptionId,
      );

      if (!mounted) return;

      setState(() {
        _isRedeeming = false;
        _redemptionId = null;

        switch (result.status) {
          case PracticeRedemptionStatus.purchased:
            _redemptionError = null;
            break;

          case PracticeRedemptionStatus.insufficientLeaves:
            _redemptionError = 'Not enough leaves yet.';
            break;

          case PracticeRedemptionStatus.allowanceRemaining:
            _redemptionError = null;
            break;
        }
      });
    } catch (error) {
      debugPrint('LeafPoints redemption failed: $error');

      if (!mounted) return;

      setState(() {
        _isRedeeming = false;
        _redemptionError = 'Could not confirm your exchange. Please try again.';
      });
    }
  }

  Widget _buildRedemptionCard(HomeCardTheme theme) {
    return ListenableBuilder(
      listenable: _leaves,
      builder: (context, child) {
        const cost = PracticeRepository.redemptionCost;
        const questions = PracticeRepository.questionsPerRedemption;

        final balance = _leaves.balance;
        final canAfford = balance >= cost;
        final retrying = _redemptionId != null;
        final missingLeaves = cost - balance;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              theme.foreground.withValues(alpha: 0.08),
              theme.background,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.border),
          ),
          child: Column(
            children: [
              Text(
                'Grow a little more',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.foreground,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const BloomMascot(
                              character: MascotCharacter.leaf,
                              size: 36,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$cost',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: theme.foreground,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'LeafPoints',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward, color: theme.foreground, size: 22),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '+$questions',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: theme.foreground,
                          ),
                        ),
                        Text(
                          'Questions',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      !_leaves.isLoaded ||
                          _isRedeeming ||
                          _practice.canPractice ||
                          (!canAfford && !retrying)
                      ? null
                      : _redeemQuestions,
                  child: Text(
                    _isRedeeming
                        ? 'Exchanging leaves...'
                        : retrying
                        ? 'Retry exchange'
                        : 'Exchange $cost leaves',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your balance: $balance leaves',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.foreground,
                ),
              ),
              if (!canAfford && !retrying) ...[
                const SizedBox(height: 4),
                Text(
                  'You need $missingLeaves more '
                  '${missingLeaves == 1 ? 'leaf' : 'leaves'}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: theme.foreground),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'Extra questions are valid until midnight.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: theme.foreground),
              ),
              if (_redemptionError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _redemptionError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.foreground,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDailyLimit(HomeCardTheme theme) {
    return Column(
      children: [
        if (theme.mascotId != null)
          theme.mascot(100)
        else
          const BloomMascot(character: MascotCharacter.cactus, size: 100),
        const SizedBox(height: 14),
        Text(
          'Daily practice complete!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: theme.foreground,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'You have used your available questions today. '
          'Ready to grow a little more?',
          textAlign: TextAlign.center,
          style: TextStyle(color: theme.foreground, fontSize: 14),
        ),

        const SizedBox(height: 14),

        _buildRedemptionCard(theme),

        const SizedBox(height: 12),

        Text(
          'Or come back tomorrow for '
          '${DailyPracticeController.freeDailyQuestions} free questions.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: theme.foreground),
        ),

        if (kDebugMode) ...[
          const SizedBox(height: 20),
          Divider(color: theme.border),
          Text(
            'DEVELOPER TOOLS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final success = await _practice.debugResetDailyQuestions();

                if (!mounted) return;

                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not reset daily questions.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.refresh),
              label: Text('Reset daily questions (DEV)'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummary(HomeCardTheme theme) {
    return Column(
      children: [
        if (theme.mascotId != null)
          theme.mascot(100)
        else
          const BloomMascot(character: MascotCharacter.cactus, size: 100),

        const SizedBox(height: 12),

        Text(
          'Practice complete!',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: theme.foreground,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          '$_correctAnswers correct • $_incorrectAnswers incorrect',
          style: TextStyle(color: theme.foreground),
        ),

        const SizedBox(height: 16),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              theme.foreground.withValues(alpha: 0.12),
              theme.background,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                'LEAVES THIS SESSION',
                style: TextStyle(
                  color: theme.foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_netLeaves >= 0 ? '+' : ''}$_netLeaves',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: theme.foreground,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _practice.canPractice
                ? () {
                    setState(() {
                      _startSession();
                    });
                  }
                : () {
                    setState(() {
                      _sessionComplete = false;
                      _wasDailyLimited = true;
                      _hasChecked = false;
                      _submissionId = null;
                      _selectedAnswer = null;
                      _saveFailed = false;
                    });
                  },
            icon: Icon(
              _practice.canPractice
                  ? Icons.arrow_forward
                  : Icons.check_circle_outline,
            ),
            label: Text(
              _practice.canPractice
                  ? (_practice.hasUnlimitedPractice
                        ? 'Start next session'
                        : (_practice.hasUnlimitedPractice
                              ? 'Start next session'
                              : 'Continue practicing'))
                  : 'Daily practice completed',
            ),
          ),
        ),
      ],
    );
  }
}
