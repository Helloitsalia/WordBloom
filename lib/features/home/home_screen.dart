import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/vocabulary_word.dart';
import '../../data/services/collection_preferences.dart';
import '../../data/services/vocabulary_repository.dart';
import '../../data/services/word_rotation_clock.dart';
import '../../data/services/word_rotation_preferences.dart';
import '../../data/services/word_rotation_resolver.dart';
import '../../data/services/word_rotation_service.dart';
import '../../data/services/widget_refresh_service.dart';
import '../premium/entitlement_service.dart';
import '../../data/services/widget_service.dart';
import '../../data/services/widget_theme_preferences.dart';
import '../../shared/widgets/leaf_balance_badge.dart';
import '../../shared/widgets/bloom_mascot.dart';
import '../practice/word_practice_card.dart';
import 'widgets/daily_word_card.dart';
import 'widgets/garden_progress_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _displayDate = DateTime.now();
  late Future<List<VocabularyWord>> _wordsFuture;

  bool _isPracticing = false;

  WordRotationInterval _rotationInterval = WordRotationService.freeInterval;

  int _rotationRequest = 0;
  VocabularyWord? _practiceWord;

  @override
  void initState() {
    super.initState();

    _loadAppearance();

    WordRotationClock.changes.addListener(_refreshDisplayDate);

    WordRotationPreferences.changes.addListener(_onRotationPolicyChanged);

    EntitlementService.instance.addListener(_onRotationPolicyChanged);

    CollectionPreferences.changes.addListener(_onCollectionsChanged);

    _wordsFuture = _loadWordsAndSyncWidget();
  }

  @override
  void dispose() {
    CollectionPreferences.changes.removeListener(_onCollectionsChanged);

    WordRotationClock.changes.removeListener(_refreshDisplayDate);

    WordRotationPreferences.changes.removeListener(_onRotationPolicyChanged);

    EntitlementService.instance.removeListener(_onRotationPolicyChanged);

    super.dispose();
  }

  Future<void> _loadAppearance() async {
    try {
      await Future.wait([
        WidgetThemePreferences.loadTheme(),
        WidgetService.loadGardenTheme(),
      ]);
    } catch (error) {
      debugPrint('Could not load Home appearance: $error');
    }
  }

  void _refreshDisplayDate() {
    if (!mounted) return;

    final now = DateTime.now();

    final previousSlot = WordRotationService.slotNumber(
      interval: _rotationInterval,
      date: _displayDate,
    );

    final currentSlot = WordRotationService.slotNumber(
      interval: _rotationInterval,
      date: now,
    );

    if (previousSlot == currentSlot) return;

    setState(() {
      _displayDate = now;
    });
  }

  Future<void> _onRotationPolicyChanged() async {
    final request = ++_rotationRequest;

    try {
      final interval = await WordRotationResolver.loadEffective();

      await WidgetThemePreferences.loadTheme();

      if (!mounted || request != _rotationRequest) return;

      if (interval == _rotationInterval) {
        _refreshDisplayDate();
        await _syncWidgets();
        return;
      }

      setState(() {
        _rotationInterval = interval;
        _displayDate = DateTime.now();
      });

      await _syncWidgets();
    } catch (error) {
      debugPrint('Could not refresh word rotation: $error');
    }
  }

  void _onCollectionsChanged() {
    if (!mounted) return;

    setState(() {
      _isPracticing = false;
      _practiceWord = null;
      _displayDate = DateTime.now();
      _wordsFuture = _loadWordsAndSyncWidget();
    });
  }

  Future<List<VocabularyWord>> _loadWordsAndSyncWidget() async {
    final words = await VocabularyRepository().loadSelectedWords();

    final request = ++_rotationRequest;
    final interval = await WordRotationResolver.loadEffective();

    if (mounted && request == _rotationRequest) {
      setState(() {
        _rotationInterval = interval;
        _displayDate = DateTime.now();
      });
    }

    if (mounted && words.isNotEmpty) {
      _syncWidgets();
    }

    return words;
  }

  Future<void> _syncWidgets() async {
    try {
      await WidgetRefreshService.refreshAll();
    } catch (error) {
      debugPrint('Widget synchronization failed: $error');
    }
  }

  VocabularyWord selectTodaysWord(List<VocabularyWord> words) {
    return WordRotationService.select(
      words,
      interval: _rotationInterval,
      date: _displayDate,
    );
  }

  void _startPractice(VocabularyWord word) {
    setState(() {
      _practiceWord = word;
      _isPracticing = true;
    });
  }

  void _finishPractice() {
    setState(() {
      _isPracticing = false;
      _practiceWord = null;
      _displayDate = DateTime.now();
    });
  }

  Widget _buildWelcomeHeader(bool compact) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: compact ? 6 : 10),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, gardener!',
                  style: TextStyle(
                    color: AppColors.sageDark,
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Ready to grow today?',
                  style: TextStyle(
                    color: AppColors.sageSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          LeafBalanceBadge(),
        ],
      ),
    );
  }

  Widget _buildWordSection() {
    return FutureBuilder<List<VocabularyWord>>(
      future: _wordsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Text("Could not load today's word.");
        }

        final words = snapshot.data ?? [];

        if (words.isEmpty) {
          return const Text('No vocabulary words available yet.');
        }

        final todaysWord = selectTodaysWord(words);

        if (_isPracticing) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WordPracticeCard(
                word: _practiceWord ?? todaysWord,
                allWords: words,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _finishPractice,
                icon: const Icon(
                  Icons.arrow_back,
                  color: AppColors.sagePrimary,
                ),
                label: const Text(
                  "Back to Today's Word",
                  style: TextStyle(color: AppColors.sagePrimary),
                ),
              ),
            ],
          );
        }

        return DailyWordCard(
          word: todaysWord,
          onLearnPressed: () => _startPractice(todaysWord),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        centerTitle: false,
        titleSpacing: 20,
        actions: _isPracticing
            ? const [
                Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: Center(child: LeafBalanceBadge()),
                ),
              ]
            : null,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BloomMascot(character: MascotCharacter.cactus, size: 34),
            SizedBox(width: 8),
            Text.rich(
              TextSpan(
                text: 'Word',
                style: TextStyle(
                  color: AppColors.sageDark,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                ),
                children: [
                  TextSpan(
                    text: 'Bloom',
                    style: TextStyle(color: AppColors.sagePrimary),
                  ),
                ],
              ),
              semanticsLabel: 'WordBloom',
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableHeight = constraints.maxHeight;

            final compact = availableHeight < 650;
            final veryCompact = availableHeight < 540;

            final spacing = veryCompact
                ? 6.0
                : compact
                ? 9.0
                : 12.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 0, 16, compact ? 8 : 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: availableHeight - (compact ? 8 : 12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!_isPracticing) ...[
                      _buildWelcomeHeader(compact),
                      SizedBox(height: spacing),
                    ] else
                      const SizedBox(height: 8),
                    _buildWordSection(),
                    if (!_isPracticing) ...[
                      SizedBox(height: spacing),
                      const GardenProgressCard(),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
