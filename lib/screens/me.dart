import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

final meProvider = FutureProvider.autoDispose((ref) => ref.watch(apiProvider).me());
final statsProvider = FutureProvider.autoDispose((ref) => ref.watch(apiProvider).stats());

/// Me: plan, wardrobe stats, settings.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text('Your wardrobe, outfits, calendar and wishlist will be deleted for good.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Delete', style: TextStyle(color: Theme.of(c).colorScheme.error)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).deleteAccount(); // logs out; the router goes to Welcome
    } on ApiError catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final me = ref.watch(meProvider);
    final stats = ref.watch(statsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(meProvider);
          ref.invalidate(statsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            // ---- who + plan
            me.when(
              loading: () => const SizedBox(height: 60),
              error: (e, _) => Text(e.toString()),
              data: (u) => Row(children: [
                Expanded(child: Text(u['email'] as String? ?? '', style: t.titleMedium)),
                _Badge(premium: u['is_premium'] == true),
              ]),
            ),
            const SizedBox(height: 16),
            stats.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(e.toString()),
              data: (s) => _Stats(stats: s),
            ),
            const SizedBox(height: 28),
            // ---- settings
            Text('Account', style: t.titleSmall),
            const SizedBox(height: 8),
            _Tile(icon: Icons.logout, label: 'Log out', onTap: () => ref.read(authProvider).logout()),
            _Tile(
              icon: Icons.delete_forever_outlined,
              label: 'Delete account',
              danger: true,
              onTap: () => _deleteAccount(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.stats});
  final Map<String, dynamic> stats;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final limits = stats['limits'] as Map?;
    final byCat = Map<String, dynamic>.from(stats['by_category'] as Map? ?? {});
    final mostWorn = (stats['most_worn'] as List).cast<Map>();
    final neverWorn = (stats['never_worn'] as List).cast<Map>();
    final neverCount = stats['never_worn_count'] as int? ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // plan usage (Free only)
        if (limits != null)
          _Box(children: [
            Text('Free plan', style: t.titleMedium),
            const SizedBox(height: 12),
            _Usage(label: 'Items', used: stats['items_total'] as int, total: limits['items'] as int),
            _Usage(label: 'Outfits', used: stats['outfits_total'] as int, total: limits['outfits'] as int),
            _Usage(label: 'Wishlist', used: stats['wishlist_total'] as int, total: limits['wishlist'] as int),
            _Usage(
              label: 'Studio looks',
              used: (limits['studio_total'] as int) - (limits['studio_left'] as int),
              total: limits['studio_total'] as int,
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: () => context.push('/paywall'), child: const Text('Go Premium')),
          ]),
        if (limits != null) const SizedBox(height: 16),

        // numbers
        Row(children: [
          _Number(value: '${stats['items_total']}', label: 'items'),
          const SizedBox(width: 10),
          _Number(value: '${stats['outfits_total']}', label: 'outfits'),
          const SizedBox(width: 10),
          _Number(value: '${stats['days_logged_this_month']}', label: 'days logged\nthis month'),
        ]),
        const SizedBox(height: 16),

        // by category
        if (byCat.isNotEmpty)
          _Box(children: [
            Text('Your wardrobe', style: t.titleMedium),
            const SizedBox(height: 10),
            for (final e in byCat.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(width: 90, child: Text(categoryLabels[e.key] ?? e.key)),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (e.value as int) / (stats['items_total'] as int),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                      backgroundColor: AppColors.line,
                    ),
                  ),
                  SizedBox(width: 32, child: Text('${e.value}', textAlign: TextAlign.right)),
                ]),
              ),
          ]),
        const SizedBox(height: 16),

        // most worn
        _Box(children: [
          Text('Most worn', style: t.titleMedium),
          const SizedBox(height: 10),
          if (mostWorn.isEmpty)
            const Text('Mark outfits as worn in the calendar to see your favourites.',
                style: TextStyle(color: AppColors.muted))
          else
            _Strip(items: mostWorn, caption: (i) => '${i['times_worn']}×'),
        ]),
        const SizedBox(height: 16),

        // never worn
        if (neverCount > 0)
          _Box(children: [
            Text('Never worn ($neverCount)', style: t.titleMedium),
            const SizedBox(height: 4),
            const Text('Give these a try this week?', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 10),
            _Strip(items: neverWorn),
          ]),
      ],
    );
  }
}

class _Strip extends StatelessWidget {
  const _Strip({required this.items, this.caption});
  final List<Map> items;
  final String Function(Map item)? caption;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: caption == null ? 84 : 104,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final it in items)
              GestureDetector(
                onTap: () => context.push('/item/${it['id']}'),
                child: Container(
                  width: 76,
                  margin: const EdgeInsets.only(right: 8),
                  child: Column(children: [
                    Container(
                      height: 76,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
                      child: it['image_url'] == null
                          ? const Icon(Icons.checkroom, color: AppColors.muted)
                          : Image.network(it['image_url'] as String, fit: BoxFit.contain),
                    ),
                    if (caption != null) ...[
                      const SizedBox(height: 4),
                      Text(caption!(it), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ]),
                ),
              ),
          ],
        ),
      );
}

class _Usage extends StatelessWidget {
  const _Usage({required this.label, required this.used, required this.total});
  final String label;
  final int used;
  final int total;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(label)),
            Text('$used of $total', style: const TextStyle(color: AppColors.muted)),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: total == 0 ? 0 : (used / total).clamp(0, 1).toDouble(),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            backgroundColor: AppColors.line,
          ),
        ]),
      );
}

class _Number extends StatelessWidget {
  const _Number({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
      );
}

class _Box extends StatelessWidget {
  const _Box({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.premium});
  final bool premium;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: premium ? AppColors.accent : AppColors.line,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(premium ? 'Premium' : 'Free',
            style: TextStyle(color: premium ? Colors.white : AppColors.text, fontSize: 12)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap, this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Theme.of(context).colorScheme.error : AppColors.text;
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(label, style: TextStyle(color: color)),
        onTap: onTap,
      ),
    );
  }
}
