import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// After tapping a photo on a shop page: choose the category, then save to the wishlist.
class WishlistNewScreen extends ConsumerStatefulWidget {
  const WishlistNewScreen({super.key, required this.product});
  final Map<String, dynamic> product;

  @override
  ConsumerState<WishlistNewScreen> createState() => _WishlistNewScreenState();
}

class _WishlistNewScreenState extends ConsumerState<WishlistNewScreen> {
  String? _category;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).addWish(widget.product, _category!);
      ref.invalidate(wishlistProvider);
      if (mounted) context.pop();
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isPlanLimit) {
        context.pushReplacement('/paywall', extra: e.code);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = widget.product;
    final price = p['price'] != null ? '${p['price']} ${p['currency'] ?? ''}' : null;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
        title: const Text('Add to wishlist', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                children: [
                  Container(
                    height: 340,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(28)),
                    child: Image.network(p['image_url'] as String, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 20),
                  if (p['brand'] != null)
                    Text(p['brand'] as String, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  if (p['name'] != null)
                    Text(p['name'] as String,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                  if (price != null) ...[
                    const SizedBox(height: 4),
                    Text(price, style: t.titleMedium),
                  ],
                  const SizedBox(height: 24),
                  const Text('What is it?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  CategoryPills(
                    options: categories,
                    labels: categoryLabels,
                    selected: _category,
                    onTap: (c) => setState(() => _category = c),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                onPressed: _category == null || _saving ? null : _save,
                child: _saving
                    ? const Row(mainAxisSize: MainAxisSize.min, children: [
                        SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                        SizedBox(width: 12),
                        Text('Cutting it out…'),
                      ])
                    : const Text('Add to wishlist', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
