import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/outfit_canvas.dart';
import '../widgets/ui.dart';
import 'calendar_tab.dart';

/// Calendar | Saved.
class OutfitsScreen extends ConsumerStatefulWidget {
  const OutfitsScreen({super.key});

  @override
  ConsumerState<OutfitsScreen> createState() => _OutfitsScreenState();
}

class _OutfitsScreenState extends ConsumerState<OutfitsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(outfitsProvider).value?.length;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              'Outfits',
              trailing: RoundButton(
                icon: Icons.add,
                label: 'New outfit',
                dark: true,
                onTap: () => context.push('/outfits/new'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: PillSwitch(
                labels: ['Calendar', count == null ? 'Saved' : 'Saved · $count'],
                selected: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
            Expanded(child: _tab == 0 ? const CalendarTab() : const _Saved()),
          ],
        ),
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
          return EmptyState(
            icon: Icons.grid_view_rounded,
            title: 'No outfits yet',
            text: 'Put together your first look from the pieces in your wardrobe.',
            button: 'New outfit',
            onTap: () => context.push('/outfits/new'),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(outfitsProvider.future),
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 12,
              childAspectRatio: 0.7,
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
    final n = (outfit['items'] as List).length;
    return GestureDetector(
      onTap: () => context.push('/outfit/${outfit['id']}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: outfit['mode'] == 'canvas' ? const Color(0xFFF4F4F4) : AppColors.card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: outfit['mode'] == 'canvas'
                  ? Center(child: OutfitCanvasView(pieces: CanvasPiece.fromOutfit(outfit)))
                  : urls.isEmpty
                      ? const Center(child: Icon(Icons.checkroom, color: AppColors.muted))
                      : GridView.count(
                          crossAxisCount: urls.length == 1 ? 1 : 2,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          children: [
                            for (final u in urls)
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration:
                                    BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                                child: Image.network(u, fit: BoxFit.contain),
                              ),
                          ],
                        ),
            ),
          ),
          const SizedBox(height: 8),
          Text(outfit['name'] as String? ?? 'Outfit',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          Text('$n ${n == 1 ? 'piece' : 'pieces'}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      ),
    );
  }
}
