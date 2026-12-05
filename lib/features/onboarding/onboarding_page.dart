import 'package:material_ui/material_ui.dart';

import '../../data/services/collection_preferences.dart';

class OnboardingPage extends StatefulWidget {
  final VoidCallback onCompleted;
  final bool isEditing;
  final Set<String>? initialSelection;

  const OnboardingPage({
    super.key,
    required this.onCompleted,
    this.isEditing = false,
    this.initialSelection,
  });

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final Set<String> _selected;

  bool _saving = false;

  static const _green = Color(0xFF365A48);
  static const _cream = Color(0xFFF8F6EE);

  @override
  void initState() {
    super.initState();

    _selected = {...?widget.initialSelection};

    if (_selected.isEmpty) {
      _selected.add(CollectionPreferences.everydayEnglish);
    }
  }

  void _toggleCollection(String id) {
    if (_saving) return;

    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  Future<void> _continue() async {
    if (_selected.isEmpty || _saving) return;

    setState(() => _saving = true);

    try {
      await CollectionPreferences.saveSelectedCollections(_selected);

      if (!widget.isEditing) {
        await CollectionPreferences.completeOnboarding();
      }

      if (!mounted) return;

      widget.onCompleted();
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save preferences. Please try again.'),
        ),
      );
    }
  }

  Widget _collectionCard({
    required String id,
    required String title,
    required String description,
    required IconData icon,
    required Color background,
    required Color foreground,
  }) {
    final selected = _selected.contains(id);

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? foreground : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _saving ? null : () => _toggleCollection(id),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, size: 34, color: foreground),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: foreground,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: _cream,
        appBar: widget.isEditing
            ? AppBar(
                backgroundColor: _cream,
                foregroundColor: _green,
                elevation: 0,
                title: const Text('Learning collections'),
              )
            : null,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.eco_outlined, size: 72, color: _green),
                    const SizedBox(height: 16),
                    Text(
                      widget.isEditing
                          ? 'Grow your own way'
                          : 'Welcome to WordBloom',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        color: _green,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.isEditing
                          ? 'Choose the vocabulary you want to explore.'
                          : 'Grow your vocabulary, one word at a time.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, color: _green),
                    ),
                    const SizedBox(height: 40),
                    const Text(
                      'What would you like to learn?',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: _green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Choose one or both collections.'),
                    const SizedBox(height: 20),
                    _collectionCard(
                      id: CollectionPreferences.everydayEnglish,
                      title: 'Everyday English',
                      description: 'Build confidence in daily conversations, work and education.',
                      icon: Icons.eco_outlined,
                      background: const Color(0xFFE0EADB),
                      foreground: _green,
                    ),
                    const SizedBox(height: 14),
                    _collectionCard(
                      id: CollectionPreferences.bookworm,
                      title: 'Bookworm',
                      description: 'Discover beautiful, expressive and literary vocabulary.',
                      icon: Icons.auto_stories_outlined,
                      background: const Color(0xFFEEE3CE),
                      foreground: const Color(0xFF795F43),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'More collections are growing...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF788477),
                      ),
                    ),
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: _selected.isEmpty || _saving
                          ? null
                          : _continue,
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.isEditing
                                  ? 'Save changes'
                                  : 'Start growing',
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.isEditing
                          ? 'Your saved words and Garden progress will stay safe.'
                          : 'You can change your collections later.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
