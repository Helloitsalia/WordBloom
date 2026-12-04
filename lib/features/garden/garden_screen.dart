
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/vocabulary_word.dart';
import '../../data/services/vocabulary_repository.dart';
import '../../shared/widgets/expandable_word_card.dart';
import '../saved/saved_words_controller.dart';
import 'learning_progress_controller.dart';

enum GardenTab { planted, repeat, saved }

class GardenScreen extends StatefulWidget {
  const GardenScreen({super.key});

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen> {
  final LearningProgressController _learning =
      LearningProgressController.instance;

  final SavedWordsController _saved =
      SavedWordsController.instance;

  final VocabularyRepository _repository =
      VocabularyRepository();

  final TextEditingController _searchController =
      TextEditingController();

  GardenTab _selectedTab = GardenTab.planted;

  String _searchQuery = '';

  late final Future<List<VocabularyWord>> _wordsFuture;

  @override
  void initState() {
    super.initState();
    _learning.load();
    _wordsFuture = _repository.loadWords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _sectionTitle {
    switch (_selectedTab) {
      case GardenTab.planted:
        return 'My Planted Words';
      case GardenTab.repeat:
        return 'Words to Review';
      case GardenTab.saved:
        return 'My Saved Words';
    }
  }

  String get _sectionDescription {
    switch (_selectedTab) {
      case GardenTab.planted:
        return '${_learning.learnedWordsCount} words are growing in your Garden.';
      case GardenTab.repeat:
        return '${_learning.repeatWordsCount} words are waiting for another practice session.';
      case GardenTab.saved:
        return 'Your favorite words, anytime you need them.';
    }
  }

  String get _emptyMessage {
    switch (_selectedTab) {
      case GardenTab.planted:
        return 'Your garden is waiting for its first word. 🌱';
      case GardenTab.repeat:
        return 'No words to review yet! 🌻';
      case GardenTab.saved:
        return _saved.savedCount == 0
            ? 'No saved words yet 🌷\n'
                'Explore Discover and bookmark a word!'
            : 'No matching saved words.';
    }
  }

  bool _matchesSelectedTab(VocabularyWord word) {
    switch (_selectedTab) {
      case GardenTab.planted:
        return _learning.isPlanted(word.id);
      case GardenTab.repeat:
        return _learning.isInRepeat(word.id);
      case GardenTab.saved:
        return _saved.isSaved(word.id) &&
            word.word.toLowerCase().contains(
              _searchQuery.toLowerCase().trim(),
            );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([_learning, _saved]),
        builder: (context, child) {
          return SafeArea(
            child: CustomScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'My Garden 🌻',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.sageDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Grow your vocabulary, one word at a time.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.sageSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Existing Garden counters
                        Row(
                          children: [
                            Expanded(
                              child: _buildCountCard(
                                assetPath:
                                    'assets/images/garden/potted_seedling.png',
                                count: _learning.learnedWordsCount,
                                label: 'Planted Words',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildCountCard(
                                assetPath:
                                    'assets/images/garden/watering_can.png',
                                count: _learning.repeatWordsCount,
                                label: 'Words to Repeat',
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Garden tabs
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.sageCard,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: AppColors.sageBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildGardenTab(
                                  label: 'Planted',
                                  tab: GardenTab.planted,
                                ),
                              ),
                              Expanded(
                                child: _buildGardenTab(
                                  label: 'Repeat',
                                  tab: GardenTab.repeat,
                                ),
                              ),
                              Expanded(
                                child: _buildGardenTab(
                                  label: 'Saved',
                                  tab: GardenTab.saved,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _sectionTitle,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.sageDark,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _sectionDescription,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.sageSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_selectedTab == GardenTab.saved)
                              Image.asset(
                                'assets/images/learning/closed_book.png',
                                width: 60,
                                height: 60,
                                fit: BoxFit.contain,
                              ),
                          ],
                        ),

                        if (_selectedTab == GardenTab.saved) ...[
                          const SizedBox(height: 18),
                          _buildSavedSummary(),
                          const SizedBox(height: 16),
                          _buildSavedSearch(),
                        ],

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),

                // Vocabulary list
                FutureBuilder<List<VocabularyWord>>(
                  future: _wordsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('Could not load vocabulary.'),
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const SliverToBoxAdapter(
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final words = snapshot.data!
                        .where(_matchesSelectedTab)
                        .toList();

                    words.sort(
                      (a, b) => a.word.toLowerCase().compareTo(
                        b.word.toLowerCase(),
                      ),
                    );

                    if (words.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          child: Text(
                            _emptyMessage,
                            style: const TextStyle(
                              color: AppColors.sageSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        20, 0, 20, 20,
                      ),
                      sliver: SliverList(
                        key: ValueKey(_selectedTab),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final word = words[index];

                            return ExpandableWordCard(
                              key: ValueKey(word.id),
                              word: word,
                            );
                          },
                          childCount: words.length,
                          findChildIndexCallback: (key) {
                            if (key is! ValueKey<String>) {
                              return null;
                            }

                            final index = words.indexWhere(
                              (word) => word.id == key.value,
                            );

                            return index == -1 ? null : index;
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGardenTab({
    required String label,
    required GardenTab tab,
  }) {
    final selected = _selectedTab == tab;

    return Material(
      color: selected
          ? AppColors.sagePrimary
          : Colors.transparent,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: () {
          FocusScope.of(context).unfocus();

          setState(() {
            _selectedTab = tab;
          });
        },
        borderRadius: BorderRadius.circular(26),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected
                    ? Colors.white
                    : AppColors.sageDark,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSavedSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFB9D4C1),
        ),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/learning/bookmark_leaf.png',
            width: 26,
            height: 34,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'My Collection',
              style: TextStyle(
                color: Color(0xFF304F40),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF9E1E9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_saved.savedCount} words saved',
              style: const TextStyle(
                color: Color(0xFF944A70),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedSearch() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Search saved words...',
        prefixIcon: const Icon(
          Icons.search,
          color: Color(0xFF526B5D),
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },
              ),
        filled: true,
        fillColor: const Color(0xFFE3E9E1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      onChanged: (value) {
        setState(() => _searchQuery = value);
      },
    );
  }

  Widget _buildCountCard({
    required String assetPath,
    required int count,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sageCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.sageBorder,
        ),
      ),
      child: Row(
        children: [
          Image.asset(
            assetPath,
            width: 64,
            height: 76,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.sageDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.sageSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
