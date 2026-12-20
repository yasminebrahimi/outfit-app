import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

class WardrobeScreen extends ConsumerStatefulWidget {
  const WardrobeScreen({super.key});

  @override
  ConsumerState<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends ConsumerState<WardrobeScreen> {
  String? _filter; // category, null = all

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Wardrobe'),
          bottom: const TabBar(tabs: [Tab(text: 'My items'), Tab(text: 'Wishlist')]),
        ),
        body: TabBarView(
          children: [
            items.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _Message(text: e.toString(), button: 'Try again', onTap: () => ref.invalidate(itemsProvider)),
              data: (all) {
                if (all.isEmpty) {
                  return _Message(
                    text: 'Your wardrobe is empty.\nAdd your favourite pieces first.',
                    button: 'Add an item',
                    onTap: () => context.push('/add'),
                  );
                }
                final shown = _filter == null ? all : all.where((i) => i['category'] == _filter).toList();
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(itemsProvider.future),
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _filters()),
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        sliver: SliverGrid.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: shown.length,
                          itemBuilder: (_, i) => _ItemCard(item: shown[i]),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const _Message(text: 'Your wishlist is coming soon.'),
          ],
        ),
      ),
    );
  }

  Widget _filters() => SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: const Text('All'), selected: _filter == null, onSelected: (_) => setState(() => _filter = null)),
            ),
            for (final c in categories)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(categoryLabels[c]!),
                  selected: _filter == c,
                  onSelected: (_) => setState(() => _filter = c),
                ),
              ),
          ],
        ),
      );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final url = item['image_url'] as String?;
    return GestureDetector(
      onTap: () => context.push('/item/${item['id']}'),
      child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Center(
              child: url == null
                  ? const Icon(Icons.checkroom, color: AppColors.muted)
                  : Image.network(url, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item['name'] as String? ?? categoryLabels[item['category']] ?? 'Item',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.button, this.onTap});
  final String text;
  final String? button;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            if (button != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onTap, child: Text(button!)),
            ],
          ],
        ),
      ),
    );
  }
}
