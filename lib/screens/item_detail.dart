import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

class ItemDetailScreen extends ConsumerWidget {
  const ItemDetailScreen({super.key, required this.id});
  final String id;

  Future<void> _setCategory(BuildContext context, WidgetRef ref, String category) async {
    try {
      await ref.read(apiProvider).updateItem(id, {'category': category});
      ref.invalidate(itemProvider(id));
      ref.invalidate(itemsProvider);
    } on ApiError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this item?'),
        content: const Text("You can't undo this."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(apiProvider).deleteItem(id);
      ref.invalidate(itemsProvider);
      if (context.mounted) context.pop();
    } on ApiError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(itemProvider(id));
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref)),
      ]),
      body: item.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (it) {
          final url = it['image_url'] as String?;
          final worn = it['times_worn'] as int? ?? 0;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              Container(
                height: 380,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
                child: url == null
                    ? const Icon(Icons.checkroom, size: 64, color: AppColors.muted)
                    : Image.network(url, fit: BoxFit.contain),
              ),
              const SizedBox(height: 16),
              Text('Worn $worn ${worn == 1 ? 'time' : 'times'}', style: t.bodyLarge?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 20),
              Text('Category', style: t.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categories)
                    ChoiceChip(
                      label: Text(categoryLabels[c]!),
                      selected: it['category'] == c,
                      onSelected: (_) => _setCategory(context, ref, c),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
