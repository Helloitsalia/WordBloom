import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'bloom_mascot.dart';

class BloomPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showSubtitle;
  final double mascotSize;

  const BloomPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showSubtitle = true,
    this.mascotSize = 120,
  });

  @override
  Widget build(BuildContext context) {
    final isGarden = title == 'Garden';
    final isDiscover = title == 'Discover';
    final hasMascot = isGarden || isDiscover;

    return Row(
      children: [
        if (!hasMascot) ...[
          const Icon(
            Icons.settings_outlined,
            color: AppColors.sagePrimary,
            size: 28,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  color: AppColors.sageDark,
                ),
              ),
              if (showSubtitle) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.sageSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hasMascot) ...[
          const SizedBox(width: 12),
          BloomMascot(
            character: isGarden
                ? MascotCharacter.cactus
                : MascotCharacter.planet,
            size: mascotSize,
          ),
        ],
      ],
    );
  }
}
