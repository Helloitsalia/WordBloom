import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/vocabulary_word.dart';
import '../../data/services/vocabulary_repository.dart';
import '../../shared/widgets/expandable_word_card.dart';
import '../../shared/widgets/bloom_page_header.dart';
import '../../shared/widgets/bloom_search_bar.dart';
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

  final SavedWordsController _saved = SavedWordsController.instance;

  final VocabularyRepository _repository = VocabularyRepository();

  final TextEditingController _searchController = TextEditingController();

  GardenTab _selectedTab = GardenTab.planted;

  String _searchQuery = '';

  late final Future<List<VocabularyWord>> _wordsFuture;

  bool get _isSearching => _searchQuery.trim().isNotEmpty;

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

  String get _emptyMessage {
    switch (_selectedTab) {
      case GardenTab.planted:
        return 'Your garden is waiting for its first word.';
      case GardenTab.repeat:
        return 'No words to review yet.';
      case GardenTab.saved:
        return 'No saved words yet.';
    }
  }

  bool _belongsToCollection(VocabularyWord word, GardenTab tab) {
    switch (tab) {
      case GardenTab.planted:
        return _learning.isPlanted(word.id);
      case GardenTab.repeat:
        return _learning.isInRepeat(word.id);
      case GardenTab.saved:
        return _saved.isSaved(word.id);
    }
  }

  bool _matchesWord(VocabularyWord word) {
    if (_isSearching) {
      final query = _searchQuery.trim().toLowerCase();

      final inGarden = GardenTab.values.any(
        (tab) => _belongsToCollection(word, tab),
      );

      return inGarden && word.word.toLowerCase().contains(query);
    }

    return _belongsToCollection(word, _selectedTab);
  }

  String _collectionLabel(VocabularyWord word) {
    final labels = <String>[];

    if (_learning.isPlanted(word.id)) {
      labels.add('Planted');
    }

    if (_learning.isInRepeat(word.id)) {
      labels.add('Repeat');
    }

    if (_saved.isSaved(word.id)) {
      labels.add('Saved');
    }

    return labels.join(' \u00B7 ');
  }

  void _selectCollection(GardenTab tab) {
    FocusScope.of(context).unfocus();
    _searchController.clear();

    setState(() {
      _selectedTab = tab;
      _searchQuery = '';
    });
  }

  Widget _buildCollectionCard({
    required GardenTab tab,
    required IconData icon,
    required int count,
    required String label,
  }) {
    final selected = !_isSearching && _selectedTab == tab;

    final foreground = selected ? Colors.white : AppColors.sagePrimary;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.sagePrimary : AppColors.sageCard,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _selectCollection(tab),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24, color: foreground),
                const SizedBox(height: 7),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.sageDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: selected ? Colors.white : AppColors.sageSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([_learning, _saved]),
        builder: (context, child) {
          return SafeArea(
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const BloomPageHeader(
                          title: 'Garden',
                          subtitle: 'Every word is a seed.',
                        ),
                        const SizedBox(height: 18),

                        Row(
                          children: [
                            Expanded(
                              child: _buildCollectionCard(
                                tab: GardenTab.planted,
                                icon: Icons.eco_outlined,
                                count: _learning.learnedWordsCount,
                                label: 'Planted',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildCollectionCard(
                                tab: GardenTab.repeat,
                                icon: Icons.refresh_rounded,
                                count: _learning.repeatWordsCount,
                                label: 'Repeat',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildCollectionCard(
                                tab: GardenTab.saved,
                                icon: Icons.bookmark_outline_rounded,
                                count: _saved.savedCount,
                                label: 'Saved',
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        BloomSearchBar(
                          controller: _searchController,
                          hintText: 'Search your garden...',
                          query: _searchQuery,
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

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
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final words = snapshot.data!.where(_matchesWord).toList();

                    words.sort(
                      (a, b) =>
                          a.word.toLowerCase().compareTo(b.word.toLowerCase()),
                    );

                    if (words.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          child: Text(
                            _isSearching ? 'No matching words.' : _emptyMessage,
                            style: const TextStyle(
                              color: AppColors.sageSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      sliver: SliverList(
                        key: ValueKey(
                          _isSearching ? 'search' : _selectedTab.name,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final word = words[index];

                            return Column(
                              key: ValueKey(word.id),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_isSearching)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      8,
                                      4,
                                      8,
                                      5,
                                    ),
                                    child: Text(
                                      _collectionLabel(word),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.sageSecondary,
                                      ),
                                    ),
                                  ),
                                ExpandableWordCard(
                                  key: ValueKey(word.id),
                                  word: word,
                                ),
                              ],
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
}
