import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/outfit_canvas.dart';

final outfitProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, id) => ref.watch(apiProvider).outfit(id),
);

class OutfitDetailScreen extends ConsumerWidget {
  const OutfitDetailScreen({super.key, required this.id});
  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this outfit?'),
        content: const Text('Your items stay in your wardrobe.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(apiProvider).deleteOutfit(id);
      ref.invalidate(outfitsProvider);
      if (context.mounted) context.pop();
    } on ApiError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outfit = ref.watch(outfitProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: Text(outfit.value?['name'] as String? ?? ''),
        actions: [
          IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref)),
        ],
      ),
      body: outfit.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (o) {
          final items = (o['items'] as List).cast<Map>().map(Map<String, dynamic>.from).toList();
          if (items.isEmpty) {
            return const Center(child: Text('All items in this outfit were deleted.'));
          }
          if (o['mode'] == 'canvas') {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: OutfitCanvasView(pieces: CanvasPiece.fromOutfit(o)),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final it = items[i];
              final url = it['image_url'] as String?;
              return GestureDetector(
                onTap: () => context.push('/item/${it['id']}'),
                child: Container(
                  height: 200,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    Expanded(child: url == null ? const Icon(Icons.checkroom) : Image.network(url, fit: BoxFit.contain)),
                    const SizedBox(width: 12),
                    Text(categoryLabels[it['slot']] ?? '', style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(width: 8),
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
