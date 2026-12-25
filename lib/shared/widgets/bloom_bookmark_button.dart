import 'package:material_ui/material_ui.dart';

import '../../features/saved/saved_words_controller.dart';

class BloomBookmarkButton extends StatelessWidget {
  final String wordId;
  final Color color;
  final double iconSize;

  const BloomBookmarkButton({
    super.key,
    required this.wordId,
    required this.color,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    final controller = SavedWordsController.instance;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final isSaved = controller.isSaved(wordId);
        final isPending = controller.isPending(wordId);

        return IconButton(
          tooltip: isPending
              ? 'Updating bookmark'
              : isSaved
              ? 'Remove saved word'
              : 'Save word',
          onPressed: isPending
              ? null
              : () async {
                  final result = await controller.toggleSaved(wordId);

                  if (!context.mounted) return;

                  if (result == SavedWordOperationResult.failed) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not update bookmark. Please try again.',
                        ),
                      ),
                    );
                  }
                },
          icon: isPending
              ? SizedBox(
                  width: iconSize,
                  height: iconSize,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              : Icon(
                  isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: iconSize,
                  color: color,
                ),
        );
      },
    );
  }
}
