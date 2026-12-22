import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

class BloomPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const BloomPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  Widget _buildIcon() {
    if (title == 'Garden') {
      return const Text('\u{1F33B}', style: TextStyle(fontSize: 27));
    }

    return Icon(
      title == 'Discover'
          ? Icons.auto_stories_outlined
          : title == 'Settings'
          ? Icons.settings_outlined
          : Icons.eco_outlined,
      color: AppColors.sagePrimary,
      size: 28,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildIcon(),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  color: AppColors.sageDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: AppColors.sageSecondary),
        ),
      ],
    );
  }
}
