import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../data/services/calendar_day_service.dart';
import '../data/services/word_rotation_clock.dart';
import '../data/services/collection_preferences.dart';
import '../data/services/foreground_refresh_coordinator.dart';
import '../data/services/foreground_refresh_service.dart';
import '../features/onboarding/onboarding_page.dart';
import '../main_navigation.dart';

class WordBloomApp extends StatefulWidget {
  const WordBloomApp({super.key});

  @override
  State<WordBloomApp> createState() => _WordBloomAppState();
}

class _WordBloomAppState extends State<WordBloomApp>
    with WidgetsBindingObserver {
  late Future<bool> _onboardingFuture;
  final _refreshCoordinator = ForegroundRefreshCoordinator(
    checkCalendar: () {
      final calendarChanged = CalendarDayService.checkForChange();
      final rotationChanged = WordRotationClock.checkForChange();

      return calendarChanged || rotationChanged;
    },
    refresh: ForegroundRefreshService.refresh,
  );

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    CalendarDayService.checkForChange();

    _onboardingFuture = CollectionPreferences.isOnboardingCompleted();

    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _refreshCoordinator.start();
    }
  }

  @override
  void dispose() {
    _refreshCoordinator.dispose();
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshCoordinator.start(forceRefresh: true);
    } else {
      _refreshCoordinator.stop();
    }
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
