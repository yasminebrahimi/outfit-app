import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final count = ref.watch(itemsProvider).value?.length ?? 0;
    final missing = itemsForDailyOutfit - count;

    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
              child: missing > 0
                  ? Column(
                      children: [
                        const Icon(Icons.auto_awesome_outlined, size: 40, color: AppColors.accent),
                        const SizedBox(height: 12),
                        Text(
                          'Add $missing more ${missing == 1 ? 'item' : 'items'} to unlock daily outfits',
                          style: t.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: count / itemsForDailyOutfit,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(onPressed: () => context.push('/add'), child: const Text('Add an item')),
                      ],
                    )
                  : Column(
                      children: [
                        Text("Today's outfit", style: t.titleLarge),
                        const SizedBox(height: 8),
                        Text('Daily suggestions are coming next.', style: t.bodyMedium?.copyWith(color: AppColors.muted)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
