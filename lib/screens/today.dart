import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

final _todayProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>(
  (ref, shuffle) => ref.watch(apiProvider).today(shuffle: shuffle),
);

String _todayKey() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Home: today's outfit suggestion, or what she's already wearing today.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  int _shuffle = 0;
  bool _busy = false;

  Future<void> _wear(List<String> ids) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).wearToday(ids);
      ref.invalidate(calendarProvider(_todayKey().substring(0, 7)));
      ref.invalidate(itemsProvider);
      ref.invalidate(outfitsProvider);
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isPlanLimit) {
        context.push('/paywall', extra: e.code);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _reshuffle(Map<String, dynamic> me) {
    if (me['is_premium'] != true) {
      context.push('/paywall', extra: 'plan_limit_shuffle');
      return;
    }
    setState(() => _shuffle++);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final month = ref.watch(calendarProvider(_todayKey().substring(0, 7)));
    final wornToday = (month.value ?? const <Map<String, dynamic>>[])
        .where((e) => e['date'] == _todayKey() && e['status'] == 'worn')
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(_todayProvider(_shuffle));
          ref.invalidate(calendarProvider(_todayKey().substring(0, 7)));
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (wornToday != null)
              _Card(
                title: "You're wearing",
                subtitle: wornToday['outfit']['name'] as String? ?? 'Outfit',
                items: (wornToday['outfit']['items'] as List).cast<Map>().map(Map<String, dynamic>.from).toList(),
                footer: Row(children: const [
                  Icon(Icons.check_circle, color: AppColors.accent),
                  SizedBox(width: 8),
                  Text('Logged in your calendar'),
                ]),
              )
            else
              ref.watch(_todayProvider(_shuffle)).when(
                    loading: () => const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (e, _) => Text(e.toString(), textAlign: TextAlign.center),
                    data: (s) => s['ready'] == true ? _suggestion(context, s) : _notReady(context, t, s),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _suggestion(BuildContext context, Map<String, dynamic> s) {
    final items = (s['items'] as List).cast<Map>().map(Map<String, dynamic>.from).toList();
    final me = ref.watch(_meProvider).value ?? const {};
    return _Card(
      title: "Today's outfit",
      subtitle: 'Picked from things you haven’t worn for a while',
      items: items,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: _busy ? null : () => _wear([for (final i in items) i['id'] as String]),
            child: _busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text("I'm wearing this"),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _reshuffle(me),
            icon: Icon(me['is_premium'] == true ? Icons.shuffle : Icons.lock_outline, size: 18),
            label: const Text('Shuffle'),
          ),
        ],
      ),
    );
  }

  Widget _notReady(BuildContext context, TextTheme t, Map<String, dynamic> s) {
    final count = s['items_count'] as int? ?? 0;
    final missing = (s['min_items'] as int? ?? itemsForDailyOutfit) - count;
    final needPieces = s['hint'] == 'add_top_and_bottom_or_dress';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome_outlined, size: 40, color: AppColors.accent),
          const SizedBox(height: 12),
          Text(
            needPieces
                ? 'Add a top and a bottom, or a dress, to get daily outfits'
                : 'Add $missing more ${missing == 1 ? 'item' : 'items'} to unlock daily outfits',
            style: t.titleLarge,
            textAlign: TextAlign.center,
          ),
          if (!needPieces) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: count / (s['min_items'] as int? ?? itemsForDailyOutfit),
              borderRadius: BorderRadius.circular(4),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: () => context.push('/add'), child: const Text('Add an item')),
        ],
      ),
    );
  }
}

final _meProvider = FutureProvider.autoDispose((ref) => ref.watch(apiProvider).me());

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.subtitle, required this.items, required this.footer});
  final String title;
  final String subtitle;
  final List<Map<String, dynamic>> items;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: t.headlineSmall),
          const SizedBox(height: 4),
          Text(subtitle, style: t.bodyMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              for (final it in items)
                GestureDetector(
                  onTap: () => context.push('/item/${it['id']}'),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: it['image_url'] == null
                        ? const Icon(Icons.checkroom, color: AppColors.muted)
                        : Image.network(it['image_url'] as String, fit: BoxFit.contain),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          footer,
        ],
      ),
    );
  }
}
