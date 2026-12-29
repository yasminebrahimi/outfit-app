import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

/// Shown from the Me tab and whenever a free limit is hit.
/// Buying is added with RevenueCat later; the buttons only close for now.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key, this.reason});
  final String? reason; // e.g. "plan_limit_items", "free_studio_used_up"

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _yearly = true;

  String get _headline {
    switch (widget.reason) {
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
    const perks = [
      (Icons.all_inclusive, 'Unlimited items, outfits and wishlist'),
      (Icons.auto_awesome, 'Studio look on every item'),
      (Icons.favorite_border, 'See what goes with your wishlist'),
      (Icons.search, 'Unlimited "Is this your item?" matching'),
      (Icons.insights, 'Cost per wear and full stats'),
      (Icons.shuffle, "Reshuffle today's outfit"),
    ];
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // black top with the reason
          Container(
            color: AppColors.text,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 24, 28),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => context.pop(),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(999)),
                        child: const Text('✦ Premium', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(height: 14),
                      Text(_headline,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.6, height: 1.15)),
                      const SizedBox(height: 8),
                      const Text('Premium unlocks everything.',
                          style: TextStyle(color: Color(0xFFBBBBBB), fontSize: 15)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              children: [
                for (final (icon, text) in perks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(color: AppColors.blushSoft, shape: BoxShape.circle),
                        child: Icon(icon, size: 18),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
                    ]),
                  ),
                const SizedBox(height: 12),
                _Plan(
                  title: 'Yearly',
                  price: '€29.99 / year',
                  note: '7 days free, then €2.50 a month',
                  badge: 'Save 50%',
                  selected: _yearly,
                  onTap: () => setState(() => _yearly = true),
                ),
                const SizedBox(height: 10),
                _Plan(
                  title: 'Monthly',
                  price: '€4.99 / month',
                  note: 'Cancel any time',
                  selected: !_yearly,
                  onTap: () => setState(() => _yearly = false),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: Column(children: [
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  onPressed: () => context.pop(), // buying comes with RevenueCat
                  child: Text(_yearly ? 'Start 7 days free' : 'Continue', style: const TextStyle(fontSize: 16)),
                ),
                const SizedBox(height: 8),
                const Text('Cancel any time in your phone settings.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({
    required this.title,
    required this.price,
    required this.note,
    required this.selected,
    required this.onTap,
    this.badge,
  });
  final String title;
  final String price;
  final String note;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.blushSoft : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? AppColors.text : AppColors.chipBorder, width: selected ? 1.5 : 1),
          ),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: AppColors.text, borderRadius: BorderRadius.circular(999)),
                      child: Text(badge!,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ]),
                const SizedBox(height: 2),
                Text(note, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ]),
            ),
            Text(price, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
