import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

class CefrBadge extends StatelessWidget {
  final String level;

  const CefrBadge({super.key, required this.level});

  Color get backgroundColor {
    switch (level.toUpperCase()) {
      case 'A1':
        return AppColors.mintGreen;
      case 'A2':
        return const Color(0xFFD5E2B8);
      case 'B1':
        return const Color(0xFFF5E7CF);
      case 'B2':
        return AppColors.blossomPink;
      case 'C1':
        return AppColors.lavender;
      case 'C2':
        return AppColors.skyBlue;
      default:
        return AppColors.sageLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 34, minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        level.toUpperCase(),
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.sageDark,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
