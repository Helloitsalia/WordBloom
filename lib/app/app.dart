import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../data/services/collection_preferences.dart';
import '../features/onboarding/onboarding_page.dart';
import '../main_navigation.dart';

class WordBloomApp extends StatefulWidget {
  const WordBloomApp({super.key});

  @override
  State<WordBloomApp> createState() => _WordBloomAppState();
}

class _WordBloomAppState extends State<WordBloomApp> {
  late Future<bool> _onboardingFuture;

  @override
  void initState() {
    super.initState();
    _onboardingFuture = CollectionPreferences.isOnboardingCompleted();
  }

  void _finishOnboarding() {
    setState(() {
      _onboardingFuture = Future.value(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WordBloom',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: FutureBuilder<bool>(
        future: _onboardingFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _onboardingFuture =
                          CollectionPreferences.isOnboardingCompleted();
                    });
                  },
                  child: const Text('Try again'),
                ),
              ),
            );
          }

          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.data == true) {
            return const MainNavigation();
          }

          return OnboardingPage(onCompleted: _finishOnboarding);
        },
      ),
    );
  }
}
