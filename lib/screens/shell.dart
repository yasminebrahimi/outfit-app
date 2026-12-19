import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Bottom tabs: Home · Wardrobe · + · Outfits · Me
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  static const _tabs = ['/home', '/wardrobe', '/add', '/outfits', '/me'];

  @override
  Widget build(BuildContext context) {
    final index = _tabs.indexWhere((t) => location.startsWith(t));
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (i) {
          if (_tabs[i] == '/add') {
            context.push('/add'); // opens on top, not as a tab
          } else {
            context.go(_tabs[i]);
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.checkroom_outlined), label: 'Wardrobe'),
          NavigationDestination(icon: Icon(Icons.add_circle, size: 34), label: 'Add'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Outfits'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Me'),
        ],
      ),
    );
  }
}
