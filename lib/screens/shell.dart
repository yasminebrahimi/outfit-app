import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

/// Bottom tabs: Home · Wardrobe · + · Outfits · Me (white bar, pink add button in the middle)
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  static const _tabs = [
    (path: '/home', label: 'Home', icon: Icons.home_outlined, active: Icons.home_rounded),
    (path: '/wardrobe', label: 'Wardrobe', icon: Icons.checkroom_outlined, active: Icons.checkroom),
    (path: '/add', label: 'Add', icon: Icons.add, active: Icons.add),
    (path: '/outfits', label: 'Outfits', icon: Icons.grid_view_outlined, active: Icons.grid_view_rounded),
    (path: '/me', label: 'Me', icon: Icons.person_outline, active: Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (final t in _tabs)
                  Expanded(
                    child: t.path == '/add'
                        ? Center(
                            child: Semantics(
                              button: true,
                              label: 'Add item',
                              child: InkResponse(
                                onTap: () => context.push('/add'), // opens on top, not as a tab
                                radius: 30,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(color: AppColors.blush, shape: BoxShape.circle),
                                  child: const Icon(Icons.add, color: AppColors.text, size: 26),
                                ),
                              ),
                            ),
                          )
                        : _Tab(
                            label: t.label,
                            icon: location.startsWith(t.path) ? t.active : t.icon,
                            selected: location.startsWith(t.path),
                            onTap: () => context.go(t.path),
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.text : const Color(0xFF8A8A8A);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(fontSize: 11, color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
