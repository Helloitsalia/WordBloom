import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/vocabulary_word.dart';
import '../../data/services/collection_preferences.dart';
import '../../data/services/vocabulary_repository.dart';
import '../../data/services/widget_service.dart';
import '../../shared/widgets/leaf_balance_badge.dart';
import '../practice/word_practice_card.dart';
import 'widgets/daily_word_card.dart';
import 'widgets/garden_progress_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<VocabularyWord>> _wordsFuture;

  bool _isPracticing = false;

  @override
  void initState() {
    super.initState();

    CollectionPreferences.changes.addListener(_onCollectionsChanged);

    _wordsFuture = _loadWordsAndSyncWidget();
  }

  @override
  void dispose() {
    CollectionPreferences.changes.removeListener(_onCollectionsChanged);

    super.dispose();
  }

  void _onCollectionsChanged() {
    if (!mounted) return;

    setState(() {
      _isPracticing = false;
      _wordsFuture = _loadWordsAndSyncWidget();
    });
  }

  Future<List<VocabularyWord>> _loadWordsAndSyncWidget() async {
    final words = await VocabularyRepository().loadSelectedWords();

    if (words.isNotEmpty) {
      try {
        await WidgetService.updateDailyWord(selectTodaysWord(words));
      } catch (error) {
        debugPrint('Widget update failed: $error');
      }
    }

    return words;
  }

  VocabularyWord selectTodaysWord(List<VocabularyWord> words) {
    final today = DateTime.now();

    final dayNumber =
        DateTime.utc(
          today.year,
          today.month,
          today.day,
        ).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;

    return words[dayNumber % words.length];
  }

  void _startPractice() {
    setState(() {
      _isPracticing = true;
    });
  }

  void _finishPractice() {
    setState(() {
      _isPracticing = false;
    });
  }

  Widget _buildWelcomeHeader(bool compact) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: compact ? 10 : 16),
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
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.eco_outlined, color: AppColors.sagePrimary, size: 28),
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
                    _buildWelcomeHeader(compact),
                    SizedBox(height: spacing),
                    _buildWordSection(),
                    SizedBox(height: spacing),
                    const GardenProgressCard(),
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
