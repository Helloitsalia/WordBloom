import 'package:material_ui/material_ui.dart';

import '../../../core/theme/home_card_theme.dart';
import '../../../data/services/widget_service.dart';
import '../../garden/learning_progress_controller.dart';

class GardenProgressCard extends StatefulWidget {
  const GardenProgressCard({super.key});

  @override
  State<GardenProgressCard> createState() => _GardenProgressCardState();
}

class _GardenProgressCardState extends State<GardenProgressCard> {
  final LearningProgressController _learning =
      LearningProgressController.instance;

  static const List<int> milestones = [20, 50, 100, 250, 500, 750, 1000];

  @override
  void initState() {
    super.initState();
    _learning.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _learning,
        WidgetService.currentGardenTheme,
      ]),
      builder: (context, child) {
        final theme = HomeCardTheme.garden(
          WidgetService.currentGardenTheme.value,
        );

        final learnedWords = _learning.learnedWordsCount;

        final goalWords = milestones.firstWhere(
          (milestone) => learnedWords < milestone,
          orElse: () => 1000,
        );

        final previousGoal = milestones
            .where((milestone) => milestone < goalWords)
            .fold<int>(0, (_, milestone) => milestone);

        final progress = learnedWords >= 1000
            ? 1.0
            : ((learnedWords - previousGoal) / (goalWords - previousGoal))
                  .clamp(0.0, 1.0);

        final String rankName;

        if (learnedWords >= 1000) {
          rankName = 'WordBloom Master';
        } else if (learnedWords >= 750) {
          rankName = 'Enchanted Garden';
        } else if (learnedWords >= 500) {
          rankName = 'Botanical Haven';
        } else if (learnedWords >= 250) {
          rankName = 'Flourishing Garden';
        } else if (learnedWords >= 100) {
          rankName = 'Blooming Garden';
        } else if (learnedWords >= 50) {
          rankName = 'Growing Garden';
        } else if (learnedWords >= 20) {
          rankName = 'Seedling';
        } else {
          rankName = 'New Gardener';
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(HomeCardTheme.padding),
          decoration: theme.decoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR LEARNING JOURNEY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: theme.foreground,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  theme.mascot(90),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$learnedWords '
                          '${learnedWords == 1 ? 'word' : 'words'} learned!',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: theme.foreground,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          rankName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.foreground,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          'Every word helps your garden grow.',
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

              const SizedBox(height: 10),

              Divider(color: theme.border, height: 1),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'NEXT GARDEN MILESTONE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                        color: theme.foreground,
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Text(
                    '$learnedWords / $goalWords',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: theme.foreground,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: theme.accent.withValues(alpha: 0.25),
                  color: theme.accent,
                ),
              ),

              const SizedBox(height: 8),

              Center(
                child: Text(
                  learnedWords >= 1000
                      ? 'Your garden is in full bloom!'
                      : '${goalWords - learnedWords} more words until your next rank',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: theme.foreground),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
