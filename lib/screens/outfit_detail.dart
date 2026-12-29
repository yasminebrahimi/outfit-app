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
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFC0392B)),
            child: const Text('Delete'),
          ),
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

  /// Logs this saved outfit as worn today (a calendar entry, so no copy of the outfit is made).
  Future<void> _wearToday(BuildContext context, WidgetRef ref) async {
    final d = DateTime.now();
    final month = '${d.year}-${d.month.toString().padLeft(2, '0')}';
    final day = '$month-${d.day.toString().padLeft(2, '0')}';
    final api = ref.read(apiProvider);
    try {
      try {
        await api.addCalendarEntry(date: day, outfitId: id, status: 'worn');
      } on ApiError catch (e) {
        if (e.code != 'already_planned') rethrow;
        // already planned for today: mark that entry worn
        final entries = await api.calendarMonth(month);
        final entry = entries.firstWhere((x) => x['date'] == day && (x['outfit'] as Map)['id'] == id);
        await api.setCalendarStatus(entry['id'] as String, 'worn');
      }
      ref.invalidate(calendarProvider(month));
      ref.invalidate(itemsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Logged as today's outfit")));
      }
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
              tooltip: 'Delete outfit', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref)),
          const SizedBox(width: 4),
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
          final canvas = o['mode'] == 'canvas';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  children: [
                    Text(o['name'] as String? ?? 'Outfit',
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
                    const SizedBox(height: 4),
                    Text('${items.length} ${items.length == 1 ? 'piece' : 'pieces'}${canvas ? ' · Canvas' : ''}',
                        style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: const Color(0xFFF4F4F4), borderRadius: BorderRadius.circular(28)),
                      child: canvas
                          ? OutfitCanvasView(pieces: CanvasPiece.fromOutfit(o))
                          : GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              children: [
                                for (final it in items)
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration:
                                        BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                                    child: it['image_url'] == null
                                        ? const Icon(Icons.checkroom, color: AppColors.muted)
                                        : Image.network(it['image_url'] as String, fit: BoxFit.contain),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Pieces', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final it = items[i];
                          final label = categoryLabels[it['slot'] ?? it['category']] ?? '';
                          return GestureDetector(
                            onTap: () => context.push('/item/${it['id']}'),
                            child: SizedBox(
                              width: 80,
                              child: Column(children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  padding: const EdgeInsets.all(8),
                                  decoration:
                                      BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                                  child: it['image_url'] == null
                                      ? const Icon(Icons.checkroom, color: AppColors.muted)
                                      : Image.network(it['image_url'] as String, fit: BoxFit.contain),
                                ),
                                const SizedBox(height: 6),
                                Text(label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ]),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    onPressed: () => _wearToday(context, ref),
                    child: const Text("I'm wearing this today", style: TextStyle(fontSize: 16)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
