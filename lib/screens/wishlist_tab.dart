import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';
import 'add_item.dart' show LinkDialog;

/// Wardrobe → Wishlist: things she wants, saved from shop pages.
class WishlistTab extends ConsumerWidget {
  const WishlistTab({super.key});

  Future<void> _add(BuildContext context) async {
    final url = await showDialog<String>(context: context, builder: (_) => const LinkDialog());
    if (url == null || url.isEmpty || !context.mounted) return;
    context.push('/wishlist/shop', extra: url);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishes = ref.watch(wishlistProvider);
    return Stack(
      children: [
        wishes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
          data: (list) {
            if (list.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Save things you want to buy.\nPaste a shop link and tap the photo.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () => ref.refresh(wishlistProvider.future),
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                itemCount: list.length,
                itemBuilder: (_, i) => _WishCard(wish: list[i]),
              ),
            );
          },
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'add-wish',
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
            label: const Text('Add to wishlist'),
          ),
        ),
      ],
    );
  }
}

class _WishCard extends ConsumerWidget {
  const _WishCard({required this.wish});
  final Map<String, dynamic> wish;

  /// [context] = the wardrobe screen (for messages); [sheet] = the open sheet (closed first).
  Future<void> _run(BuildContext context, BuildContext sheet, WidgetRef ref, Future<void> Function(Api api) action,
      {bool toWardrobe = false}) async {
    Navigator.pop(sheet);
    try {
      await action(ref.read(apiProvider));
      ref.invalidate(wishlistProvider);
      if (toWardrobe) ref.invalidate(itemsProvider);
      if (context.mounted && toWardrobe) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moved to your wardrobe 🎉')));
      }
    } on ApiError catch (e) {
      if (!context.mounted) return;
      if (e.isPlanLimit) {
        context.push('/paywall', extra: e.code);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _open(BuildContext context, WidgetRef ref) {
    final id = wish['id'] as String;
    showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _GoesWith(wishId: id),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Open in shop'),
              onTap: () {
                Navigator.pop(sheet);
                context.push('/shop', extra: wish['product_url']);
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag_outlined),
              title: const Text('I bought it'),
              subtitle: const Text('Moves it to your wardrobe'),
              onTap: () => _run(context, sheet, ref, (api) => api.boughtWish(id), toWardrobe: true),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove from wishlist'),
              onTap: () => _run(context, sheet, ref, (api) => api.deleteWish(id)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final price = wish['price'] != null ? '${wish['price']} ${wish['currency'] ?? ''}' : null;
    return GestureDetector(
      onTap: () => _open(context, ref),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Center(child: Image.network(wish['image_url'] as String, fit: BoxFit.contain))),
            const SizedBox(height: 6),
            Text(wish['name'] as String? ?? 'Item',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text([wish['shop'], price].whereType<String>().join(' · '),
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}


/// "Goes with N of your items · unlocks M outfits". Premium sees which items.
class _GoesWith extends ConsumerWidget {
  const _GoesWith({required this.wishId});
  final String wishId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Map<String, dynamic>>(
      future: ref.read(apiProvider).goesWith(wishId),
      builder: (context, snap) {
        final g = snap.data;
        if (g == null) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
          );
        }
        if (g['available'] != true) return const SizedBox(height: 8);
        final count = g['count'] as int? ?? 0;
        final unlocks = g['outfits_unlocked'] as int? ?? 0;
        final locked = g['locked'] == true;
        final items = (g['items'] as List? ?? []).cast<Map>();
        final t = Theme.of(context).textTheme;
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    count == 0 ? 'Nothing in your wardrobe matches this yet' : 'Goes with $count of your items',
                    style: t.titleMedium,
                  ),
                ),
                if (locked && count > 0) const Icon(Icons.lock_outline, size: 18, color: AppColors.accent),
              ]),
              if (unlocks > 0)
                Text('Unlocks $unlocks new ${unlocks == 1 ? 'outfit' : 'outfits'}',
                    style: const TextStyle(color: AppColors.muted)),
              if (locked && count > 0) ...[
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () {
                    Navigator.pop(context);
                    context.push('/paywall', extra: 'plan_limit_goes_with');
                  },
                  child: const Text('See which ones with Premium'),
                ),
              ],
              if (!locked && items.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 64,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final it in items)
                        Container(
                          width: 64,
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(10)),
                          child: it['image_url'] == null
                              ? const Icon(Icons.checkroom, color: AppColors.muted)
                              : Image.network(it['image_url'] as String, fit: BoxFit.contain),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text('A style match, so a hint rather than a rule.',
                    style: TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ],
          ),
        );
      },
    );
  }
}
