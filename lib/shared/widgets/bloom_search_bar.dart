import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

class BloomSearchBar extends StatelessWidget {
  final String hintText;
  final String query;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  const BloomSearchBar({
    super.key,
    required this.hintText,
    required this.query,
    required this.onChanged,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      onSubmitted: (_) {
        FocusScope.of(context).unfocus();
      },
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          color: AppColors.sageSecondary,
          fontSize: 14,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.sageSecondary,
          size: 22,
        ),
        suffixIcon: query.isNotEmpty && controller != null
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  controller!.clear();
                  onChanged('');
                },
              )
            : null,
        filled: true,
        fillColor: AppColors.sageLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
