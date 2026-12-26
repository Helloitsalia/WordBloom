import 'package:material_ui/material_ui.dart';

import 'features/home/home_screen.dart';
import 'features/discover/discover_screen.dart';
import 'features/garden/garden_screen.dart';
import 'features/settings/settings_screen.dart';

import 'shared/widgets/bloom_navigation_bar.dart';
import 'shared/widgets/bloom_keyboard_scope.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final Set<int> _visitedTabs = {0};

  final _navigatorKeys = List.generate(4, (_) => GlobalKey<NavigatorState>());

  static const List<Widget> _screens = [
    HomeScreen(),
    DiscoverScreen(),
    GardenScreen(),
    SettingsScreen(),
  ];

  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _visitedTabs.add(index);
      _selectedIndex = index;
    });
  }

  Widget _buildTab(int index) {
    if (!_visitedTabs.contains(index)) {
      return const SizedBox.shrink();
    }

    final active = _selectedIndex == index;

    return TickerMode(
      enabled: active,
      child: NavigatorPopHandler<Object?>(
        enabled: active,
        onPopWithResult: (result) {
          if (!active) return;

          _navigatorKeys[index].currentState?.pop(result);
        },
        child: Navigator(
          key: _navigatorKeys[index],
          onGenerateRoute: (settings) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => _screens[index],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return BloomKeyboardScope(
      isOpen: keyboardOpen,
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: List.generate(_screens.length, _buildTab),
        ),
        bottomNavigationBar: BloomNavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onTabSelected,
        ),
      ),
    );
  }
}
