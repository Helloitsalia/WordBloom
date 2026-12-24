import 'package:material_ui/material_ui.dart';

import '../../../core/theme/home_card_theme.dart';
import '../../../data/models/vocabulary_word.dart';
import '../../../data/models/widget_theme.dart';
import '../../../data/services/widget_theme_preferences.dart';
import '../../saved/saved_words_controller.dart';

class DailyWordCard extends StatelessWidget {
  final VocabularyWord word;
  final VoidCallback onLearnPressed;

  const DailyWordCard({
    super.key,
    required this.word,
    required this.onLearnPressed,
  });

  @override
  Widget build(BuildContext context) {
    final savedController = SavedWordsController.instance;

    return ValueListenableBuilder<WidgetTheme>(
      valueListenable: WidgetThemePreferences.currentTheme,
      builder: (context, selectedTheme, child) {
        final theme = HomeCardTheme.word(selectedTheme);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(HomeCardTheme.padding),
          decoration: theme.decoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "TODAY'S WORD",
                      style: TextStyle(
                        color: theme.foreground,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: savedController,
                    builder: (context, child) {
                      final isSaved = savedController.isSaved(word.id);

                      return IconButton(
                        tooltip: isSaved
                            ? 'Remove saved word'
                            : 'Save this word',
                        onPressed: () async {
                          await savedController.toggleSaved(word.id);
                        },
                        icon: Icon(
                          isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 24,
                          color: theme.foreground,
                        ),
                      );
                    },
                  ),
                ],
              ),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          word.word,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: theme.foreground,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${word.cefrLevel} \u00B7 ${word.partOfSpeech}',
                          style: TextStyle(
                            color: theme.foreground,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (theme.mascotId != null) ...[
                    const SizedBox(width: 8),
                    theme.mascot(80),
                  ],
                ],
              ),

              const SizedBox(height: 8),

              Text(
                word.definition,
                style: TextStyle(
                  color: theme.foreground,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 10),

              Divider(color: theme.border, height: 1),

              const SizedBox(height: 8),

              Text(
                'EXAMPLE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: theme.foreground,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                word.example,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  fontStyle: FontStyle.italic,
                  color: theme.foreground,
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onLearnPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.foreground,
                    foregroundColor: theme.background,
                    elevation: 0,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Practice vocabulary \u2192'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
