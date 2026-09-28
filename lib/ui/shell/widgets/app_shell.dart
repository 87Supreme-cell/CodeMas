import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/themes/app_palette.dart';

/// Screens at least this wide get a side rail instead of a bottom bar.
const double railBreakpoint = 840;

typedef _Tab = ({
  String id,
  String label,
  IconData icon,
  IconData selectedIcon
});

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

/// The five tabs around whichever tab is showing: a bottom bar on narrow
/// screens, a side rail on wide ones.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// Tapping the current tab again returns to that tab's first screen.
  void _select(int index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );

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
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final tab in _tabs)
                  NavigationRailDestination(
                    icon: Icon(tab.icon, key: ValueKey('tab-${tab.id}')),
                    selectedIcon:
                        Icon(tab.selectedIcon, key: ValueKey('tab-${tab.id}')),
                    label: Text(tab.label),
                  ),
              ],
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        key: const ValueKey('nav-bar'),
        backgroundColor: palette.glass,
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _select,
        destinations: [
          for (final tab in _tabs)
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
