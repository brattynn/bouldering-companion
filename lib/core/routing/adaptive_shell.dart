import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Breakpoint matching Material 3's medium/expanded window size class.
const double _desktopBreakpoint = 840;

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    _Destination(icon: Icons.add_task, label: 'Log Visit'),
    _Destination(icon: Icons.terrain, label: 'Routes'),
    _Destination(icon: Icons.event_note, label: 'Visits'),
    _Destination(icon: Icons.card_membership, label: 'Membership'),
  ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    // Require a deliberate swipe so it doesn't fire on small scroll drags.
    if (velocity.abs() < 200) return;
    final currentIndex = navigationShell.currentIndex;
    final newIndex = velocity < 0 ? currentIndex + 1 : currentIndex - 1;
    if (newIndex < 0 || newIndex >= _destinations.length) return;
    _onDestinationSelected(newIndex);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onDestinationSelected,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in _destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        label: Text(d.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: navigationShell),
              ],
            ),
          );
        }
        return Scaffold(
          body: GestureDetector(
            onHorizontalDragEnd: _onHorizontalDragEnd,
            child: navigationShell,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              for (final d in _destinations)
                NavigationDestination(icon: Icon(d.icon), label: d.label),
            ],
          ),
        );
      },
    );
  }
}

class _Destination {
  const _Destination({required this.icon, required this.label});

  final IconData icon;
  final String label;
}
