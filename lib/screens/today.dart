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
    final now = DateTime.now();
    final monthKey = _todayKey().substring(0, 7);
    final month = ref.watch(calendarProvider(monthKey));
    final entries = <Map<String, dynamic>>[...?month.value];
    // the week can run into next month
    final weekEnd = now.add(Duration(days: 7 - now.weekday));
    if (weekEnd.month != now.month) {
      final next = '${weekEnd.year}-${weekEnd.month.toString().padLeft(2, '0')}';
      entries.addAll(ref.watch(calendarProvider(next)).value ?? const []);
    }
    final wornToday = entries.where((e) => e['date'] == _todayKey() && e['status'] == 'worn').firstOrNull;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(_todayProvider(_shuffle));
            ref.invalidate(calendarProvider(monthKey));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            children: [
              Text(_dateLine(now), style: const TextStyle(fontSize: 13, color: AppColors.muted, letterSpacing: 0.3)),
              const SizedBox(height: 4),
              Text(_greeting(now),
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
              const SizedBox(height: 24),
              if (wornToday != null)
                _Card(
                  title: "You're wearing",
                  trailing: wornToday['outfit']['name'] as String? ?? '',
                  items: (wornToday['outfit']['items'] as List).cast<Map>().map(Map<String, dynamic>.from).toList(),
                  footer: const Row(children: [
                    Icon(Icons.check_circle, color: AppColors.text, size: 20),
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
                      data: (s) => s['ready'] == true
                          ? _suggestion(context, s)
                          : _notReady(context, Theme.of(context).textTheme, s),
                    ),
              const SizedBox(height: 24),
              _Week(now: now, entries: entries),
            ],
          ),
        ),
      ),
    );
  }

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December'];
  static const _longDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  String _dateLine(DateTime d) => '${_longDays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
  String _greeting(DateTime d) =>
      d.hour < 12 ? 'Good morning' : (d.hour < 18 ? 'Good afternoon' : 'Good evening');

  Widget _suggestion(BuildContext context, Map<String, dynamic> s) {
    final items = (s['items'] as List).cast<Map>().map(Map<String, dynamic>.from).toList();
    final me = ref.watch(_meProvider).value ?? const {};
    final premium = me['is_premium'] == true;
    return _Card(
      title: "Today's outfit",
      trailing: 'Not worn for a while',
      items: items,
      footer: Row(
        children: [
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _busy ? null : () => _wear([for (final i in items) i['id'] as String]),
              child: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text("I'm wearing this"),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
                backgroundColor: Colors.white,
                shape: const CircleBorder(),
              ),
              onPressed: _busy ? null : () => _reshuffle(me),
              child: Icon(premium ? Icons.shuffle : Icons.lock_outline, size: 20, semanticLabel: 'Shuffle'),
            ),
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
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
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
  const _Card({required this.title, required this.trailing, required this.items, required this.footer});
  final String title;
  final String trailing;
  final List<Map<String, dynamic>> items;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const Spacer(),
            Flexible(
              child: Text(trailing,
                  overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ),
          ]),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              for (final it in items)
                GestureDetector(
                  onTap: () => context.push('/item/${it['id']}'),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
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

/// "This week": 7 day tiles; today black, planned days pink.
class _Week extends StatelessWidget {
  const _Week({required this.now, required this.entries});
  final DateTime now;
  final List<Map<String, dynamic>> entries;

  String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final planned = {for (final e in entries) e['date'] as String};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Text('This week', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const Spacer(),
          GestureDetector(
            onTap: () => context.go('/outfits'),
            child: const Text('Calendar', style: TextStyle(fontSize: 13)),
          ),
        ]),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(child: _day(monday.add(Duration(days: i)), i, planned)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        const Text('Pink = outfit planned', style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }

  Widget _day(DateTime d, int i, Set<String> planned) {
    final isToday = _key(d) == _key(now);
    final isPlanned = planned.contains(_key(d));
    final bg = isToday ? AppColors.text : (isPlanned ? AppColors.blushSoft : const Color(0xFFF5F5F5));
    return Container(
      height: 64,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_TodayScreenState._days[i],
              style: TextStyle(fontSize: 11, color: isToday ? Colors.white : AppColors.muted)),
          const SizedBox(height: 4),
          Text('${d.day}',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isToday ? Colors.white : AppColors.text)),
        ],
      ),
    );
  }
}
