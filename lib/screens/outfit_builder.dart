import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/canvas_editor.dart';
import '../widgets/outfit_canvas.dart';

/// Slots shown top to bottom, like a person wears them.
const _slotOrder = ['outerwear', 'top', 'dress', 'bottom', 'shoes', 'bag', 'accessory'];

/// Slots that start with an item picked (the rest start empty).
const _startFilled = {'top', 'bottom', 'shoes'};

/// Builds an outfit in Pick mode (one row per category, swipe to choose)
/// or Canvas mode (place items freely).
class OutfitBuilderScreen extends ConsumerStatefulWidget {
  const OutfitBuilderScreen({super.key});

  @override
  ConsumerState<OutfitBuilderScreen> createState() => _OutfitBuilderScreenState();
}

class _OutfitBuilderScreenState extends ConsumerState<OutfitBuilderScreen> {
  /// slot -> chosen item id (missing = None)
  final Map<String, String> _chosen = {};
  final List<CanvasPiece> _pieces = [];
  bool _canvas = false;
  bool _initialised = false;
  bool _saving = false;

  void _initFrom(Map<String, List<Map<String, dynamic>>> bySlot) {
    if (_initialised) return;
    _initialised = true;
    for (final slot in _startFilled) {
      final list = bySlot[slot];
      if (list != null && list.isNotEmpty) _chosen[slot] = list.first['id'] as String;
    }
  }

  Future<void> _save() async {
    final name = await showDialog<String>(context: context, builder: (_) => const _NameDialog());
    if (name == null || !mounted) return;
    setState(() => _saving = true);
    try {
      final api = ref.read(apiProvider);
      if (_canvas) {
        await api.createOutfit(
          name: name,
          itemIds: [for (final p in _pieces) p.itemId],
          canvas: [for (final p in _pieces) p.toJson()],
        );
      } else {
        await api.createOutfit(name: name, itemIds: _chosen.values.toList());
      }
      ref.invalidate(outfitsProvider);
      if (mounted) context.pop();
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isPlanLimit) {
        context.push('/paywall', extra: e.code);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsProvider);
    final count = _canvas ? _pieces.length : _chosen.length;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Close', onPressed: () => context.pop()),
        title: _ModeSwitch(canvas: _canvas, onChanged: (v) => setState(() => _canvas = v)),
        actions: [
          TextButton(
            onPressed: count == 0 || _saving ? null : _save,
            style: TextButton.styleFrom(textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (all) {
          final bySlot = <String, List<Map<String, dynamic>>>{};
          for (final it in all) {
            final cat = it['category'] as String? ?? 'accessory';
            (bySlot[cat] ??= []).add(it);
          }
          _initFrom(bySlot);
          final slots = _slotOrder.where((s) => bySlot.containsKey(s)).toList();

          if (all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Your wardrobe is empty. Add an item to start building outfits.',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 20),
                  FilledButton(onPressed: () => context.push('/add'), child: const Text('Add an item')),
                ]),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: _canvas
                    ? CanvasEditor(items: all, pieces: _pieces, onChanged: () => setState(() {}))
                    : ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    for (final slot in slots)
                      _SlotRow(
                        slot: slot,
                        items: bySlot[slot]!,
                        selectedId: _chosen[slot],
                        onChanged: (id) => setState(() {
                          if (id == null) {
                            _chosen.remove(slot);
                          } else {
                            _chosen[slot] = id;
                          }
                        }),
                      ),
                  ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One category: swipe left/right through "None" + her items in that category.
class _SlotRow extends StatefulWidget {
  const _SlotRow({required this.slot, required this.items, required this.selectedId, required this.onChanged});
  final String slot;
  final List<Map<String, dynamic>> items;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  State<_SlotRow> createState() => _SlotRowState();
}

class _SlotRowState extends State<_SlotRow> {
  late final PageController _pages;

  @override
  void initState() {
    super.initState();
    final i = widget.items.indexWhere((it) => it['id'] == widget.selectedId);
    _pages = PageController(viewportFraction: 0.42, initialPage: i < 0 ? 0 : i + 1); // page 0 = None
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: Text(categoryLabels[widget.slot]!, style: Theme.of(context).textTheme.titleSmall),
        ),
        SizedBox(
          height: 150,
          child: PageView.builder(
            controller: _pages,
            itemCount: widget.items.length + 1,
            onPageChanged: (p) => widget.onChanged(p == 0 ? null : widget.items[p - 1]['id'] as String),
            itemBuilder: (_, p) {
              final selected = p == 0 ? widget.selectedId == null : widget.items[p - 1]['id'] == widget.selectedId;
              final url = p == 0 ? null : widget.items[p - 1]['image_url'] as String?;
              return GestureDetector(
                onTap: () => _pages.animateToPage(p, duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.symmetric(horizontal: 6, vertical: selected ? 0 : 12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 2 : 1),
                  ),
                  child: p == 0
                      ? const Center(child: Text('None', style: TextStyle(color: AppColors.muted)))
                      : (url == null ? const Icon(Icons.checkroom) : Image.network(url, fit: BoxFit.contain)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Name your outfit'),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 80,
        decoration: const InputDecoration(hintText: 'e.g. Office, Date night'),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, _name.text.trim()), child: const Text('Save')),
      ],
    );
  }
}

/// Grey pill: Pick | Canvas
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.canvas, required this.onChanged});
  final bool canvas;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool value) {
      final on = canvas == value;
      return Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          onTap: () => onChanged(value),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: on ? const [BoxShadow(color: Color(0x0F000000), blurRadius: 2, offset: Offset(0, 1))] : null,
            ),
            child: Text(label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  color: on ? AppColors.text : AppColors.muted,
                )),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [seg('Pick', false), seg('Canvas', true)]),
    );
  }
}
