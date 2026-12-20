import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/outfit_canvas.dart';

/// Calendar | Saved. Calendar comes in a later step.
class OutfitsScreen extends ConsumerWidget {
  const OutfitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      initialIndex: 1, // Saved, until the calendar exists
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Outfits'),
          bottom: const TabBar(tabs: [Tab(text: 'Calendar'), Tab(text: 'Saved')]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/outfits/new'),
          icon: const Icon(Icons.add),
          label: const Text('New outfit'),
        ),
        body: const TabBarView(children: [
          Center(child: Text('Calendar is coming soon.')),
          _Saved(),
        ]),
      ),
    );
  }
}

class _Saved extends ConsumerWidget {
  const _Saved();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outfits = ref.watch(outfitsProvider);
    return outfits.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (list) {
        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text('No outfits yet.\nTap "New outfit" to make your first one.',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(outfitsProvider.future),
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) => _OutfitCard(outfit: list[i]),
          ),
        );
      },
    );
  }
}

class _OutfitCard extends StatelessWidget {
  const _OutfitCard({required this.outfit});
  final Map<String, dynamic> outfit;

  @override
  Widget build(BuildContext context) {
    final urls = (outfit['items'] as List)
        .map((e) => (e as Map)['image_url'] as String?)
        .whereType<String>()
        .take(4)
        .toList();
    return GestureDetector(
      onTap: () => context.push('/outfit/${outfit['id']}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: outfit['mode'] == 'canvas'
                  ? Center(child: OutfitCanvasView(pieces: CanvasPiece.fromOutfit(outfit)))
                  : urls.isEmpty
                  ? const Center(child: Icon(Icons.checkroom, color: AppColors.muted))
                  : GridView.count(
                      crossAxisCount: urls.length == 1 ? 1 : 2,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      children: [for (final u in urls) Image.network(u, fit: BoxFit.contain)],
                    ),
            ),
            const SizedBox(height: 6),
            Text(outfit['name'] as String? ?? 'Outfit',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
