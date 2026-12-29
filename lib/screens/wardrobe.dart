import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'wishlist_tab.dart';

class WardrobeScreen extends ConsumerStatefulWidget {
  const WardrobeScreen({super.key});

  @override
  ConsumerState<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends ConsumerState<WardrobeScreen> {
  String? _filter; // category, null = all
  String? _colour; // colour name, null = all
  int _tab = 0; // 0 = my items, 1 = wishlist
  bool _searching = false;
  final _search = TextEditingController();
  String get _query => _search.text.trim().toLowerCase();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Name, brand, category and colour names, so "black", "jacket" or "zara" all work.
  static bool _matches(Map<String, dynamic> item, String q) {
    if (q.isEmpty) return true;
    final words = [
      item['name'],
      item['brand'],
      item['category'],
      categoryLabels[item['category']],
      for (final c in _coloursOf(item)) c['name'],
    ].whereType<String>().join(' ').toLowerCase();
    return q.split(RegExp(r'\s+')).every(words.contains);
  }

  void _closeSearch() => setState(() {
        _searching = false;
        _search.clear();
      });

  static List<Map<String, dynamic>> _coloursOf(Map<String, dynamic> item) =>
      [for (final c in (item['colours'] as List? ?? const [])) Map<String, dynamic>.from(c as Map)];

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsProvider);
    final all = items.value ?? const <Map<String, dynamic>>[];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search: black, jacket, Zara…',
                        prefixIcon: const Icon(Icons.search),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: AppColors.text, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  TextButton(onPressed: _closeSearch, child: const Text('Cancel')),
                ]),
              )
            else
              PageHeader(
                'Wardrobe',
                trailing: _tab == 0
                    ? RoundButton(icon: Icons.search, label: 'Search', onTap: () => setState(() => _searching = true))
                    : null,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: _Switch(
                labels: [items.hasValue ? 'My items · ${all.length}' : 'My items', 'Wishlist'],
                selected: _tab,
                onChanged: (i) => setState(() {
                  _tab = i;
                  if (i == 1) {
                    _searching = false;
                    _search.clear();
                  }
                }),
              ),
            ),
            Expanded(
              child: _tab == 1
                  ? const WishlistTab()
                  : items.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) =>
                          _Message(text: e.toString(), button: 'Try again', onTap: () => ref.invalidate(itemsProvider)),
                      data: (all) => all.isEmpty
                          ? _Message(
                              text: 'Your wardrobe is empty.\nAdd your favourite pieces first.',
                              button: 'Add an item',
                              onTap: () => context.push('/add'),
                            )
                          : _list(all),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(List<Map<String, dynamic>> all) {
    // colours she actually owns, most common first
    final count = <String, int>{};
    final hexOf = <String, String>{};
    for (final it in all) {
      for (final c in _coloursOf(it)) {
        final n = c['name'] as String;
        count[n] = (count[n] ?? 0) + 1;
        hexOf[n] = c['hex'] as String;
      }
    }
    final colours = count.keys.toList()..sort((a, b) => count[b]!.compareTo(count[a]!));

    final shown = all.where((i) {
      if (_filter != null && i['category'] != _filter) return false;
      if (_colour != null && !_coloursOf(i).any((c) => c['name'] == _colour)) return false;
      return _matches(i, _query);
    }).toList();
    final groups = [
      for (final c in categories)
        if (shown.any((i) => i['category'] == c)) (cat: c, items: shown.where((i) => i['category'] == c).toList()),
    ];

    return RefreshIndicator(
      onRefresh: () => ref.refresh(itemsProvider.future),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              children: [
                _Pill(label: 'All', selected: _filter == null, onTap: () => setState(() => _filter = null)),
                for (final c in categories)
                  if (all.any((i) => i['category'] == c))
                    _Pill(
                      label: categoryLabels[c]!,
                      selected: _filter == c,
                      onTap: () => setState(() => _filter = _filter == c ? null : c),
                    ),
              ],
            ),
          ),
          if (colours.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  const Text('Colour', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  for (final n in colours)
                    _Dot(
                      name: n,
                      hex: hexOf[n]!,
                      selected: _colour == n,
                      onTap: () => setState(() => _colour = _colour == n ? null : n),
                    ),
                ]),
              ),
            ),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Text(
                  _query.isNotEmpty ? 'Nothing matches "${_search.text.trim()}"' : 'Nothing matches these filters',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted)),
            ),
          for (var g = 0; g < groups.length; g++)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Text(categoryLabels[groups[g].cat]!,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('${groups[g].items.length}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.62,
                    children: [
                      for (final it in groups[g].items) _ItemCard(item: it),
                      if (g == groups.length - 1 && _query.isEmpty) const _AddTile(),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Grey pill with two options, the selected one white.
class _Switch extends StatelessWidget {
  const _Switch({required this.labels, required this.selected, required this.onChanged});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(999)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: i == selected
                        ? const [BoxShadow(color: Color(0x0F000000), blurRadius: 2, offset: Offset(0, 1))]
                        : null,
                  ),
                  child: Text(labels[i],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: i == selected ? FontWeight.w600 : FontWeight.w500,
                        color: i == selected ? AppColors.text : AppColors.muted,
                      )),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.text : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: selected ? null : Border.all(color: AppColors.chipBorder),
            ),
            child: Text(label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: selected ? Colors.white : AppColors.text)),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.name, required this.hex, required this.selected, required this.onTap});
  final String name;
  final String hex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colour = Color(int.parse(hex.substring(1), radix: 16) | 0xFF000000);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(left: 8),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? AppColors.text : Colors.transparent, width: 2),
          ),
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: colour,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFDDDDDD)),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile();

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      AspectRatio(
        aspectRatio: 3 / 4,
        child: Semantics(
          button: true,
          label: 'Add an item',
          child: GestureDetector(
            onTap: () => context.push('/add'),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.chipBorder, width: 1.5),
              ),
              child: const Icon(Icons.add, color: AppColors.muted),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final url = item['image_url'] as String?;
    return GestureDetector(
      onTap: () => context.push('/item/${item['id']}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
              child: url == null
                  ? const Icon(Icons.checkroom, color: AppColors.muted)
                  : Image.network(url, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item['name'] as String? ?? categoryLabels[item['category']] ?? 'Item',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.button, this.onTap});
  final String text;
  final String? button;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            if (button != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onTap, child: Text(button!)),
            ],
          ],
        ),
      ),
    );
  }
}
