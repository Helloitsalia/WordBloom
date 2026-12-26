import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/bloom_search_bar.dart';
import '../../shared/widgets/cefr_badge.dart';
import '../../shared/widgets/bloom_page_header.dart';
import '../../shared/widgets/bloom_keyboard_scope.dart';
import '../../shared/widgets/bloom_empty_state.dart';
import '../../shared/widgets/bloom_mascot.dart';

import '../../data/models/vocabulary_word.dart';
import '../../shared/widgets/expandable_word_card.dart';
import '../../data/services/vocabulary_repository.dart';
import '../../data/services/vocabulary_search_service.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final VocabularyRepository _repository = VocabularyRepository();

  late Future<List<VocabularyWord>> _wordsFuture;

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _selectedLevel = 'All';

  final List<String> _levels = ['All', 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  @override
  void initState() {
    super.initState();
    _wordsFuture = _repository.loadWords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _resetScroll() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Widget _buildLevelFilter(String level) {
    final selected = _selectedLevel == level;

    final color = level == 'All'
        ? AppColors.sageLight
        : CefrBadge(level: level).backgroundColor;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.sagePrimary : color,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            if (_selectedLevel == level) return;
            _resetScroll();
            setState(() => _selectedLevel = level);
          },
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                level,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.sageDark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<VocabularyWord> _filterWords(List<VocabularyWord> words) {
    return VocabularySearchService.search(
      words,
      query: _searchQuery,
      level: _selectedLevel,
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
          title: 'Discover',
          subtitle: 'Find your next word.',
          showSubtitle: !keyboardOpen,
          mascotSize: keyboardOpen ? 48 : 120,
        ),
      ),
      body: FutureBuilder<List<VocabularyWord>>(
        future: _wordsFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load vocabulary:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final words = _filterWords(snapshot.data!);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: BloomSearchBar(
                  controller: _searchController,
                  hintText: 'Search words...',
                  query: _searchQuery,
                  onChanged: (value) {
                    if (_searchQuery == value) return;
                    _resetScroll();
                    setState(() => _searchQuery = value);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (int i = 0; i < _levels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 5),
                      Expanded(child: _buildLevelFilter(_levels[i])),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${words.length} words',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.sageSecondary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: words.isEmpty
                    ? const SingleChildScrollView(
                        child: BloomEmptyState(
                          character: MascotCharacter.planet,
                          title: 'No matching words',
                          description:
                              'Try another search or choose a different level.',
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: words.length,
                        itemBuilder: (context, index) {
                          final word = words[index];

                          return ExpandableWordCard(
                            key: ValueKey(word.id),
                            word: word,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
