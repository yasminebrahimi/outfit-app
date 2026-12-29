import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/ui.dart';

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
            child: const Text('Delete', style: TextStyle(color: Color(0xFFC0392B))),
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
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(meProvider);
            ref.invalidate(statsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              const PageHeader('Me'),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    me.when(
                      loading: () => const SizedBox(height: 64),
                      error: (e, _) => Text(e.toString()),
                      data: (u) {
                        final email = u['email'] as String? ?? '';
                        return Row(children: [
                          Container(
                            width: 52,
                            height: 52,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: AppColors.blush, shape: BoxShape.circle),
                            child: Text(email.isEmpty ? '?' : email[0].toUpperCase(),
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                          ),
                          _Badge(premium: u['is_premium'] == true),
                        ]);
                      },
                    ),
                    const SizedBox(height: 20),
                    stats.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.only(top: 60),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => Text(e.toString()),
                      data: (s) => _Stats(stats: s),
                    ),
                    const SizedBox(height: 28),
                    const Text('Account', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(children: [
                        _Tile(icon: Icons.logout, label: 'Log out', onTap: () => ref.read(authProvider).logout()),
                        const Divider(height: 1, indent: 56, color: AppColors.line),
                        _Tile(
                          icon: Icons.delete_outline,
                          label: 'Delete account',
                          danger: true,
                          onTap: () => _deleteAccount(context, ref),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.text, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Free plan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 14),
              _Usage(label: 'Items', used: stats['items_total'] as int, total: limits['items'] as int),
              _Usage(label: 'Outfits', used: stats['outfits_total'] as int, total: limits['outfits'] as int),
              _Usage(label: 'Wishlist', used: stats['wishlist_total'] as int, total: limits['wishlist'] as int),
              _Usage(
                label: 'Studio looks',
                used: (limits['studio_total'] as int) - (limits['studio_left'] as int),
                total: limits['studio_total'] as int,
              ),
              const SizedBox(height: 6),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.blush, foregroundColor: AppColors.text),
                onPressed: () => context.push('/paywall'),
                child: const Text('Go Premium'),
              ),
            ]),
          ),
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
            Text('Your wardrobe', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
                      color: AppColors.text,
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
          Text('Most worn', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
          _Box(pink: true, children: [
            Text('Never worn ($neverCount)', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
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
            Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14))),
            Text('$used of $total', style: const TextStyle(color: Color(0xFFBBBBBB), fontSize: 13)),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: total == 0 ? 0 : (used / total).clamp(0, 1).toDouble(),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            color: used >= total ? const Color(0xFFFF8A80) : AppColors.blush,
            backgroundColor: const Color(0xFF333333),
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
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
      );
}

class _Box extends StatelessWidget {
  const _Box({required this.children, this.pink = false});
  final List<Widget> children;
  final bool pink;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: pink ? AppColors.blushSoft : AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: pink ? null : Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.premium});
  final bool premium;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: premium ? AppColors.text : AppColors.blushSoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(premium ? '✦ Premium' : 'Free',
            style: TextStyle(color: premium ? Colors.white : AppColors.text, fontSize: 12, fontWeight: FontWeight.w600)),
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
    final color = danger ? const Color(0xFFC0392B) : AppColors.text;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      leading: Icon(icon, color: color, size: 22),
      title: Text(label, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w500)),
      trailing: danger ? null : const Icon(Icons.chevron_right, color: AppColors.muted),
      onTap: onTap,
    );
  }
}
