import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(color: AppColors.blush, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                const Text('Outfit', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 20),
              // pink panel with a "today's outfit" card
              Expanded(
                child: Container(
                  decoration: BoxDecoration(color: AppColors.blushSoft, borderRadius: BorderRadius.circular(32)),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(28),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 280),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [BoxShadow(color: Color(0x1A111111), blurRadius: 30, offset: Offset(0, 16))],
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Text("Today's outfit", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        children: const [
                          _Tile(icon: Icons.checkroom, color: AppColors.text),
                          _Tile(icon: Icons.dry_cleaning, color: Color(0xFFD9B48F)),
                          _Tile(icon: Icons.shopping_bag_outlined, color: Color(0xFF7C93B5)),
                          _Tile(icon: Icons.ice_skating_outlined, color: AppColors.text),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.text, borderRadius: BorderRadius.circular(999)),
                        child: const Text("I'm wearing this",
                            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Wear more of what\nyou already own.',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.8, height: 1.1)),
              const SizedBox(height: 10),
              const Text('Snap your clothes, get clean studio photos, and an outfit ready every morning.',
                  style: TextStyle(fontSize: 15, color: AppColors.muted, height: 1.45)),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                onPressed: () => context.push('/add'),
                child: const Text('Add your first item', style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => context.push('/login'),
                child: const Text('I already have an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
        child: Icon(icon, size: 40, color: color),
      );
}
