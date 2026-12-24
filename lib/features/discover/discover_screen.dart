import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/bloom_search_bar.dart';
import '../../shared/widgets/cefr_badge.dart';
import '../../shared/widgets/bloom_page_header.dart';

import '../../data/models/vocabulary_word.dart';
import '../../shared/widgets/expandable_word_card.dart';
import '../../data/services/vocabulary_repository.dart';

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
    super.dispose();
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
    final filtered = words.where((word) {
      final matchesLevel =
          _selectedLevel == 'All' || word.cefrLevel == _selectedLevel;

      final query = _searchQuery.toLowerCase().trim();

      final matchesSearch =
          word.word.toLowerCase().contains(query) ||
          word.definition.toLowerCase().contains(query);

      return matchesLevel && matchesSearch;
    }).toList();

    filtered.sort(
      (a, b) => a.word.toLowerCase().compareTo(b.word.toLowerCase()),
    );

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 136,
        centerTitle: false,
        titleSpacing: 20,
        title: const BloomPageHeader(
          title: 'Discover',
          subtitle: 'Find your next word.',
          showSubtitle: true,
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
                child: ListView.builder(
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
