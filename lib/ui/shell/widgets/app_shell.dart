import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';

/// Screens at least this wide get a side rail instead of a bottom bar.
const double railBreakpoint = 840;

typedef _Tab = ({
  String id,
  String label,
  IconData icon,
  IconData selectedIcon
});

/// Home leads back to the landing page. It isn't a tab of its own, so it
/// is never the selected one.
const _Tab _home = (
  id: 'home',
  label: 'Home',
  icon: Icons.home_outlined,
  selectedIcon: Icons.home,
);

/// In branch order; see `StatefulShellRoute` in `routing/router.dart`.
const List<_Tab> _tabs = [
  (
    id: 'learn',
    label: 'Learn',
    icon: Icons.school_outlined,
    selectedIcon: Icons.school
  ),
  (
    id: 'library',
    label: 'Library',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book
  ),
  (
    id: 'teacher',
    label: 'Teacher',
    icon: Icons.forum_outlined,
    selectedIcon: Icons.forum
  ),
  (
    id: 'extra-credit',
    label: 'Extra credit',
    icon: Icons.rocket_launch_outlined,
    selectedIcon: Icons.rocket_launch
  ),
  (
    id: 'resources',
    label: 'Resources',
    icon: Icons.public_outlined,
    selectedIcon: Icons.public
  ),
];

/// Home and the five tabs around whichever tab is showing: a bottom bar on
/// narrow screens, a side rail on wide ones.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// Home first, then the tabs, so a destination's index is its branch
  /// index plus one.
  static const List<_Tab> _destinations = [_home, ..._tabs];

  int get _selectedIndex => navigationShell.currentIndex + 1;

  /// Home goes to the landing page. Tapping the current tab again returns
  /// to that tab's first screen.
  void _select(BuildContext context, int index) {
    if (index == 0) {
      context.go(Routes.home);
      return;
    }
    final branch = index - 1;
    navigationShell.goBranch(
      branch,
      initialLocation: branch == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    if (MediaQuery.sizeOf(context).width >= railBreakpoint) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              key: const ValueKey('nav-rail'),
              backgroundColor: palette.glass,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) => _select(context, index),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final tab in _destinations)
                  NavigationRailDestination(
                    icon: Icon(tab.icon, key: ValueKey('tab-${tab.id}')),
                    selectedIcon:
                        Icon(tab.selectedIcon, key: ValueKey('tab-${tab.id}')),
                    label: Text(tab.label),
                  ),
              ],
            ),
            // Its own semantics container: each tab's page route blocks the
            // semantics of everything painted before it in its container,
            // which in this Row would include the rail.
            Expanded(
              child: Semantics(container: true, child: navigationShell),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        key: const ValueKey('nav-bar'),
        backgroundColor: palette.glass,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => _select(context, index),
        destinations: [
          for (final tab in _destinations)
            NavigationDestination(
              icon: Icon(tab.icon, key: ValueKey('tab-${tab.id}')),
              selectedIcon:
                  Icon(tab.selectedIcon, key: ValueKey('tab-${tab.id}')),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
