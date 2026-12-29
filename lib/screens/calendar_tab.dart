import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/outfit_canvas.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _ym(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Month view. Tap a day to plan an outfit, mark it worn, or log what you wore.
class CalendarTab extends ConsumerStatefulWidget {
  const CalendarTab({super.key});

  @override
  ConsumerState<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends ConsumerState<CalendarTab> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final key = _ym(_month);
    final entries = ref.watch(calendarProvider(key));
    final byDay = <String, List<Map<String, dynamic>>>{};
    for (final e in entries.value ?? const <Map<String, dynamic>>[]) {
      (byDay[e['date'] as String] ??= []).add(e);
    }

    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - 1; // Monday first
    final cells = leading + daysInMonth;
    final today = _dateOnly(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('${_months[_month.month - 1]} ${_month.year}',
                  style: t.titleLarge?.copyWith(fontSize: 20)),
            ),
            IconButton(
                tooltip: 'Previous month', icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
            IconButton(tooltip: 'Next month', icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final w in _weekdays)
              Expanded(
                child: Text(w, textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 0.62,
          ),
          itemCount: (cells / 7).ceil() * 7,
          itemBuilder: (_, i) {
            final day = i - leading + 1;
            if (day < 1 || day > daysInMonth) return const SizedBox.shrink();
            final date = DateTime(_month.year, _month.month, day);
            return _DayCell(
              day: day,
              isToday: date == today,
              entries: byDay[_ymd(date)] ?? const [],
              onTap: () => _openDay(date, byDay[_ymd(date)] ?? const []),
            );
          },
        ),
        const SizedBox(height: 14),
        const Row(children: [
          _Legend(color: AppColors.blushSoft, text: 'Planned'),
          SizedBox(width: 16),
          _Legend(color: Color(0xFFF5F5F5), text: 'Worn', check: true),
        ]),
        if (entries.isLoading)
          const Padding(padding: EdgeInsets.only(top: 16), child: Center(child: CircularProgressIndicator())),
        if (entries.hasError)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(entries.error.toString(), textAlign: TextAlign.center),
          ),
      ],
    );
  }

  Future<void> _openDay(DateTime date, List<Map<String, dynamic>> entries) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DaySheet(date: date, month: _ym(_month)),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.isToday, required this.entries, required this.onTap});
  final int day;
  final bool isToday;
  final List<Map<String, dynamic>> entries;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final first = entries.isEmpty ? null : entries.first;
    final worn = entries.any((e) => e['status'] == 'worn');
    final firstImage = first == null
        ? null
        : ((first['outfit']['items'] as List).cast<Map>().map((i) => i['image_url'] as String?).whereType<String>().firstOrNull);
    final planned = entries.isNotEmpty && !worn;
    final bg = isToday ? AppColors.text : (planned ? AppColors.blushSoft : const Color(0xFFF7F7F7));
    final fg = isToday ? Colors.white : AppColors.text;
    return Semantics(
      button: true,
      label: '$day${worn ? ', worn' : planned ? ', planned' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$day', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
                  if (worn) ...[
                    const SizedBox(width: 2),
                    Icon(Icons.check, size: 11, color: fg),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Expanded(
                child: firstImage == null
                    ? const SizedBox.shrink()
                    : Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                        child: Image.network(firstImage, fit: BoxFit.contain),
                      ),
              ),
              if (entries.length > 1)
                Text('+${entries.length - 1}', style: TextStyle(fontSize: 10, color: isToday ? Colors.white70 : AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text, this.check = false});
  final Color color;
  final String text;
  final bool check;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
        child: check ? const Icon(Icons.check, size: 11) : null,
      ),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ]);
  }
}

/// One day: its outfits, mark worn / planned, remove, add another.
class _DaySheet extends ConsumerWidget {
  const _DaySheet({required this.date, required this.month});
  final DateTime date;
  final String month;

  bool get _canWear => !date.isAfter(_dateOnly(DateTime.now()));

  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function(Api api) action) async {
    try {
      await action(ref.read(apiProvider));
      ref.invalidate(calendarProvider(month));
      ref.invalidate(itemsProvider);
    } on ApiError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _addOutfit(BuildContext context, WidgetRef ref) async {
    final outfit = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _OutfitPicker(),
    );
    if (outfit == null || !context.mounted) return;
    // A past day: she's logging what she wore. Today or later: a plan.
    final status = date.isBefore(_dateOnly(DateTime.now())) ? 'worn' : 'planned';
    await _run(context, ref,
        (api) => api.addCalendarEntry(date: _ymd(date), outfitId: outfit['id'] as String, status: status));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final entries = (ref.watch(calendarProvider(month)).value ?? const <Map<String, dynamic>>[])
        .where((e) => e['date'] == _ymd(date))
        .toList();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}', style: t.titleLarge),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _canWear ? 'Nothing logged for this day yet.' : 'Nothing planned yet.',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
            for (final e in entries)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 64, height: 80, child: _OutfitThumb(outfit: Map<String, dynamic>.from(e['outfit']))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e['outfit']['name'] as String? ?? 'Outfit',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          if (_canWear)
                            _WornToggle(
                              worn: e['status'] == 'worn',
                              onTap: () => _run(context, ref,
                                  (api) => api.setCalendarStatus(
                                      e['id'] as String, e['status'] == 'worn' ? 'planned' : 'worn')),
                            )
                          else
                            const Text('Planned', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove from this day',
                      icon: const Icon(Icons.close),
                      onPressed: () => _run(context, ref, (api) => api.deleteCalendarEntry(e['id'] as String)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            FilledButton.icon(
              onPressed: () => _addOutfit(context, ref),
              icon: const Icon(Icons.add),
              label: Text(date.isBefore(_dateOnly(DateTime.now())) ? 'Log an outfit I wore' : 'Plan an outfit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WornToggle extends StatelessWidget {
  const _WornToggle({required this.worn, required this.onTap});
  final bool worn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: worn,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: worn ? AppColors.text : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: worn ? null : Border.all(color: AppColors.chipBorder),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(worn ? Icons.check : Icons.radio_button_unchecked, size: 16, color: worn ? Colors.white : AppColors.text),
            const SizedBox(width: 6),
            Text(worn ? 'Worn' : 'Mark as worn',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: worn ? Colors.white : AppColors.text)),
          ]),
        ),
      ),
    );
  }
}

/// Pick one of her saved outfits.
class _OutfitPicker extends ConsumerWidget {
  const _OutfitPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outfits = ref.watch(outfitsProvider);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: outfits.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
          data: (list) {
            if (list.isEmpty) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('No saved outfits yet.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(context);
                      context.push('/outfits/new');
                    },
                    child: const Text('Make an outfit'),
                  ),
                ]),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text('Choose an outfit', style: Theme.of(context).textTheme.titleLarge),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.7,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => Navigator.pop(context, list[i]),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(children: [
                          Expanded(child: _OutfitThumb(outfit: list[i])),
                          Text(list[i]['name'] as String? ?? 'Outfit',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Small preview: the canvas layout, or up to 4 item photos.
class _OutfitThumb extends StatelessWidget {
  const _OutfitThumb({required this.outfit});
  final Map<String, dynamic> outfit;

  @override
  Widget build(BuildContext context) {
    if (outfit['mode'] == 'canvas') {
      return Center(child: OutfitCanvasView(pieces: CanvasPiece.fromOutfit(outfit)));
    }
    final urls = (outfit['items'] as List)
        .map((e) => (e as Map)['image_url'] as String?)
        .whereType<String>()
        .take(4)
        .toList();
    if (urls.isEmpty) return const Icon(Icons.checkroom, color: AppColors.muted);
    return GridView.count(
      crossAxisCount: urls.length == 1 ? 1 : 2,
      physics: const NeverScrollableScrollPhysics(),
      children: [for (final u in urls) Image.network(u, fit: BoxFit.contain)],
    );
  }
}
