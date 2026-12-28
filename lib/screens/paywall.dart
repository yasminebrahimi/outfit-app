import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

/// Shown from the Me tab and whenever a free limit is hit.
/// Buying is added with RevenueCat later; the buttons only close for now.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, this.reason});
  final String? reason; // e.g. "plan_limit_items", "free_studio_used_up"

  String get _headline {
    switch (reason) {
      case 'plan_limit_items':
        return "You've filled your 50 free spots";
      case 'plan_limit_outfits':
        return "You've saved your 20 free outfits";
      case 'plan_limit_wishlist':
        return "Your wishlist is full (10 items)";
      case 'plan_limit_goes_with':
        return 'See what goes with it';
      case 'plan_limit_shuffle':
        return 'Want another idea for today?';
      case 'free_studio_used_up':
        return "You've used your 10 free studio looks";
      default:
        return 'Get more from your wardrobe';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const perks = [
      'Unlimited items, outfits and wishlist',
      'Studio look on every item',
      'See what goes with your wishlist',
      'Unlimited "Is this your item?" matching',
      'Cost per wear and full stats',
      'Reshuffle today\'s outfit',
    ];
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(_headline, style: t.headlineMedium),
            const SizedBox(height: 8),
            Text('Premium unlocks everything.', style: t.bodyLarge?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 24),
            for (final p in perks)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  const Icon(Icons.check_circle, color: AppColors.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(p, style: t.bodyLarge)),
                ]),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => context.pop(), child: const Text('€29.99 / year · 7 days free')),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () => context.pop(), child: const Text('€4.99 / month')),
          ],
        ),
      ),
    );
  }
}
