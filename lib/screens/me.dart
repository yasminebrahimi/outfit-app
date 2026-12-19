import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';

final meProvider = FutureProvider.autoDispose((ref) => ref.watch(apiProvider).me());

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final count = ref.watch(itemsProvider).value?.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: me.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (user) {
          final premium = user['is_premium'] == true;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(user['email'] as String? ?? '', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(premium ? 'Premium' : 'Free plan', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 20),
              _Stat(label: 'Items in wardrobe', value: count?.toString() ?? '–'),
              if (!premium) _Stat(label: 'Studio looks left', value: '${user['free_studio_left'] ?? '–'}'),
              const SizedBox(height: 20),
              if (!premium)
                FilledButton(onPressed: () => context.push('/paywall'), child: const Text('Go Premium')),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.read(authProvider).logout(),
                child: const Text('Log out'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.card,
        elevation: 0,
        child: ListTile(title: Text(label), trailing: Text(value, style: Theme.of(context).textTheme.titleLarge)),
      );
}
