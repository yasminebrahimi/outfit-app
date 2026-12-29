import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/ui.dart';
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
    return wishes.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.favorite_border,
            title: 'Your wishlist is empty',
            text: 'Save things you want to buy, and see what they go with before you do.',
            button: 'Add from a shop',
            onTap: () => _add(context),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(wishlistProvider.future),
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 12,
              childAspectRatio: 0.66,
            ),
            itemCount: list.length + 1,
            itemBuilder: (_, i) => i == list.length
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 44),
                    child: AddTile(label: 'Add from a shop', onTap: () => _add(context)),
                  )
                : _WishCard(wish: list[i]),
          ),
        );
      },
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
    final price = wish['price'] != null ? '${wish['price']} ${wish['currency'] ?? ''}' : null;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Container(
                  width: 72,
                  height: 72,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                  child: Image.network(wish['image_url'] as String, fit: BoxFit.contain),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(wish['name'] as String? ?? 'Item',
                        maxLines: 2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    if (wish['shop'] != null || price != null)
                      Text([wish['shop'], price].whereType<String>().join(' · '),
                          style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  ]),
                ),
              ]),
              _GoesWith(wishId: id),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _run(context, sheet, ref, (api) => api.boughtWish(id), toWardrobe: true),
                icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                label: const Text('I bought it · move to wardrobe'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  context.push('/shop', extra: wish['product_url']);
                },
                icon: const Icon(Icons.storefront_outlined, size: 20),
                label: const Text('Open in shop'),
              ),
              TextButton(
                onPressed: () => _run(context, sheet, ref, (api) => api.deleteWish(id)),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFC0392B)),
                child: const Text('Remove from wishlist'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final price = wish['price'] != null ? '${wish['price']} ${wish['currency'] ?? ''}' : null;
    return GestureDetector(
      onTap: () => _open(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
              child: Image.network(wish['image_url'] as String, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 8),
          Text(wish['name'] as String? ?? 'Item',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          Text([wish['shop'], price].whereType<String>().join(' · '),
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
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
        if (g['available'] != true) return const SizedBox.shrink();
        final count = g['count'] as int? ?? 0;
        final unlocks = g['outfits_unlocked'] as int? ?? 0;
        final locked = g['locked'] == true;
        final items = (g['items'] as List? ?? []).cast<Map>();
        final t = Theme.of(context).textTheme;
        return Container(
          margin: const EdgeInsets.only(top: 18),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.blushSoft, borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    count == 0 ? 'Nothing in your wardrobe matches this yet' : 'Goes with $count of your items',
                    style: t.titleMedium?.copyWith(fontSize: 15),
                  ),
                ),
                if (locked && count > 0) const Icon(Icons.lock_outline, size: 18, color: AppColors.text),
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
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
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
