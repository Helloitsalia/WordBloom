import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/vocabulary_word.dart';
import '../../data/services/vocabulary_repository.dart';
import '../../data/services/vocabulary_search_service.dart';
import '../../shared/widgets/expandable_word_card.dart';
import '../../shared/widgets/bloom_page_header.dart';
import '../../shared/widgets/bloom_keyboard_scope.dart';
import '../../shared/widgets/bloom_search_bar.dart';
import '../../shared/widgets/bloom_empty_state.dart';
import '../../shared/widgets/bloom_mascot.dart';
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
  final ScrollController _scrollController = ScrollController();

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
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildEmptyState() {
    if (_isSearching) {
      return const BloomEmptyState(
        character: MascotCharacter.planet,
        title: 'No matching words',
        description: 'Try another search. Your little garden is still here.',
      );
    }

    switch (_selectedTab) {
      case GardenTab.planted:
        return const BloomEmptyState(
          character: MascotCharacter.cactus,
          title: 'Every garden starts with a seed',
          description: 'Practice new words and watch your little garden grow.',
        );

      case GardenTab.repeat:
        return const BloomEmptyState(
          character: MascotCharacter.leaf,
          title: 'Nothing to review yet',
          description: 'Words that need a little extra love will appear here.',
        );

      case GardenTab.saved:
        return const BloomEmptyState(
          character: MascotCharacter.owl,
          title: 'Your collection awaits',
          description:
              'Bookmark words you love and they will find a little home here.',
        );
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
      return GardenTab.values.any((tab) => _belongsToCollection(word, tab));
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

  void _resetScroll() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _selectCollection(GardenTab tab) {
    if (_selectedTab == tab && _searchQuery.isEmpty) return;
    _resetScroll();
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

    final (background, foreground) = switch (tab) {
      GardenTab.planted => (const Color(0xFFCEE7B9), const Color(0xFF3C6132)),
      GardenTab.repeat => (const Color(0xFFFFE1AF), const Color(0xFF88602E)),
      GardenTab.saved => (const Color(0xFFDCD0F4), const Color(0xFF66518C)),
    };

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? foreground : Colors.transparent,
            width: 2,
          ),
        ),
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
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: foreground,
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
    final keyboardOpen = BloomKeyboardScope.isKeyboardOpen(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: keyboardOpen ? 64 : 136,
        centerTitle: false,
        titleSpacing: 20,
        title: BloomPageHeader(
          title: 'Garden',
          subtitle: 'Every word is a seed.',
          showSubtitle: !keyboardOpen,
          mascotSize: keyboardOpen ? 48 : 120,
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([_learning, _saved]),
        builder: (context, child) {
          return SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!keyboardOpen) ...[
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
                      ],

                      BloomSearchBar(
                        controller: _searchController,
                        hintText: 'Search your garden...',
                        query: _searchQuery,
                        onChanged: (value) {
                          if (_searchQuery == value) return;
                          _resetScroll();
                          setState(() => _searchQuery = value);
                        },
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    controller: _scrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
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

                          final words = VocabularySearchService.search(
                            snapshot.data!.where(_matchesWord),
                            query: _searchQuery,
                            includeDefinitions: false,
                          );

                          if (words.isEmpty) {
                            return SliverToBoxAdapter(
                              child: _buildEmptyState(),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
