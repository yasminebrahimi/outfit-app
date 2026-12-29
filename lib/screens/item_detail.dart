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
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Delete item',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: item.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (it) {
          final url = it['image_url'] as String?;
          final worn = it['times_worn'] as int? ?? 0;
          final colours = [for (final c in (it['colours'] as List? ?? const [])) Map<String, dynamic>.from(c as Map)];
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
            children: [
              Container(
                height: 400,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(28)),
                child: url == null
                    ? const Icon(Icons.checkroom, size: 64, color: AppColors.muted)
                    : Image.network(url, fit: BoxFit.contain),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: _Stat(
                    label: 'Worn',
                    value: worn == 0 ? 'Not yet' : '$worn ${worn == 1 ? 'time' : 'times'}',
                    pink: worn == 0,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: _Stat(label: 'Category', value: categoryLabels[it['category']] ?? '—')),
              ]),
              if (colours.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text('Colours', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in colours)
                    Container(
                      padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                      decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(999)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: Color(int.parse((c['hex'] as String).substring(1), radix: 16) | 0xFF000000),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFDDDDDD)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(_cap(c['name'] as String), style: const TextStyle(fontSize: 13)),
                      ]),
                    ),
                ]),
              ],
              const SizedBox(height: 24),
              const Text('Change category', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categories)
                    Semantics(
                      button: true,
                      selected: it['category'] == c,
                      child: GestureDetector(
                        onTap: it['category'] == c ? null : () => _setCategory(context, ref, c),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: it['category'] == c ? AppColors.blushSoft : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: it['category'] == c ? AppColors.text : AppColors.chipBorder,
                              width: it['category'] == c ? 1.5 : 1,
                            ),
                          ),
                          child: Text(categoryLabels[c]!,
                              style: TextStyle(
                                  fontSize: 14, fontWeight: it['category'] == c ? FontWeight.w600 : FontWeight.w500)),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.pink = false});
  final String label;
  final String value;
  final bool pink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pink ? AppColors.blushSoft : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: pink ? null : Border.all(color: AppColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
