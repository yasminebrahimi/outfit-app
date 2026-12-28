import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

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
      appBar: AppBar(title: const Text('Add to wishlist')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              height: 300,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
              child: Image.network(p['image_url'] as String, fit: BoxFit.contain),
            ),
            const SizedBox(height: 16),
            if (p['brand'] != null) Text(p['brand'] as String, style: t.bodyLarge?.copyWith(color: AppColors.muted)),
            if (p['name'] != null) Text(p['name'] as String, style: t.titleLarge),
            if (price != null) Text(price, style: t.titleMedium),
            const SizedBox(height: 24),
            Text('What is it?', style: t.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    label: Text(categoryLabels[c]!),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _category == null || _saving ? null : _save,
              child: _saving
                  ? const Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Text('Cutting it out…'),
                    ])
                  : const Text('Add to wishlist'),
            ),
          ],
        ),
      ),
    );
  }
}
