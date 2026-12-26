import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/vocabulary_word.dart';
import '../../data/services/collection_preferences.dart';
import '../../data/services/vocabulary_repository.dart';
import '../../data/services/calendar_day_service.dart';
import '../../data/services/daily_word_service.dart';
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

  @override
  void initState() {
    super.initState();

    _loadAppearance();

    CalendarDayService.changes.addListener(_refreshDisplayDate);

    CollectionPreferences.changes.addListener(_onCollectionsChanged);

    _wordsFuture = _loadWordsAndSyncWidget();
  }

  @override
  void dispose() {
    CollectionPreferences.changes.removeListener(_onCollectionsChanged);

    CalendarDayService.changes.removeListener(_refreshDisplayDate);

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
    if (!mounted || _isPracticing) return;

    final now = DateTime.now();

    if (DailyWordService.dayNumber(date: now) ==
        DailyWordService.dayNumber(date: _displayDate)) {
      return;
    }

    setState(() {
      _displayDate = now;
    });
  }

  void _onCollectionsChanged() {
    if (!mounted) return;

    setState(() {
      _isPracticing = false;
      _displayDate = DateTime.now();
      _wordsFuture = _loadWordsAndSyncWidget();
    });
  }

  Future<List<VocabularyWord>> _loadWordsAndSyncWidget() async {
    final words = await VocabularyRepository().loadSelectedWords();

    if (words.isNotEmpty) {
      _syncDailyWordWidget(words);
    }

    return words;
  }

  Future<void> _syncDailyWordWidget(List<VocabularyWord> words) async {
    try {
      await WidgetService.updateDailyWord(DailyWordService.select(words));
    } catch (error) {
      debugPrint('Widget update failed: $error');
    }
  }

  VocabularyWord selectTodaysWord(List<VocabularyWord> words) {
    return DailyWordService.select(words, date: _displayDate);
  }

  void _startPractice() {
    setState(() {
      _isPracticing = true;
    });
  }

  void _finishPractice() {
    setState(() {
      _isPracticing = false;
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
              WordPracticeCard(word: todaysWord, allWords: words),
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

        return DailyWordCard(word: todaysWord, onLearnPressed: _startPractice);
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
