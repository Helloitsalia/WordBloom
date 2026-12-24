import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'bloom_mascot.dart';

class BloomEmptyState extends StatelessWidget {
  final MascotCharacter character;
  final String title;
  final String description;

  const BloomEmptyState({
    super.key,
    required this.character,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BloomMascot(character: character, size: 120),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.sageDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.sageSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
