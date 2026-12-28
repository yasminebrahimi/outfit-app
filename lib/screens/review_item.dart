import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

/// Uploads the photo (or the product photo picked on a shop page), shows the cutout + "Is this your item?" matches,
/// asks for a category, then saves the item.
class ReviewItemScreen extends ConsumerStatefulWidget {
  const ReviewItemScreen({super.key, required this.source});
  final AddSource source;

  @override
  ConsumerState<ReviewItemScreen> createState() => _ReviewItemScreenState();
}

class _ReviewItemScreenState extends ConsumerState<ReviewItemScreen> {
  Map<String, dynamic>? _draft;
  String? _error;
  Map<String, dynamic>? _match; // null = use her own photo
  String? _category;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _upload();
  }

  Future<void> _upload() async {
    setState(() {
      _error = null;
      _draft = null;
    });
    try {
      final api = ref.read(apiProvider);
      final product = widget.source.product;
      final draft = product != null
          ? await api.itemFromProduct(product)
          : await api.matchItem(widget.source.photoPath!);
      if (mounted) {
        setState(() {
          _draft = draft;
          // FashionCLIP's guess is pre-selected; she can tap another one
          _category ??= categories.contains(draft['suggested_category']) ? draft['suggested_category'] as String : null;
        });
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isPlanLimit) {
        context.pushReplacement('/paywall', extra: e.code);
      } else {
        setState(() => _error = e.toString());
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).confirmItem(
            draftId: _draft!['draft_id'] as String,
            category: _category!,
            match: _match,
            product: _match == null ? _draft!['product'] as Map<String, dynamic>? : null,
          );
      ref.invalidate(itemsProvider);
      if (mounted) context.go('/wardrobe');
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isPlanLimit) {
        context.pushReplacement('/paywall', extra: e.code);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
        title: const Text('New item', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final t = Theme.of(context).textTheme;

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_error!, style: t.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(onPressed: _upload, child: const Text('Try again')),
          ],
        ),
      );
    }

    if (_draft == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.source.photoPath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(File(widget.source.photoPath!), height: 260, fit: BoxFit.cover),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(widget.source.product!['image_url'] as String, height: 260, fit: BoxFit.contain),
            ),
          const SizedBox(height: 24),
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text('Cutting out your item…', style: t.bodyLarge?.copyWith(color: AppColors.muted)),
        ],
      );
    }

    final matches = (_draft!['matches'] as List).cast<Map>().map(Map<String, dynamic>.from).toList();
    final colours = [for (final c in (_draft!['colours'] as List? ?? const [])) Map<String, dynamic>.from(c as Map)];
    final guess = categoryLabels[_draft!['suggested_category']];
    final shown = (_match?['image_url'] ?? _draft!['own_photo_url']) as String;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            children: [
              // big photo with the studio-look badge
              Container(
                height: 380,
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(28)),
                child: Stack(children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 52, 32, 32),
                      child: Image.network(shown, fit: BoxFit.contain),
                    ),
                  ),
                  if (_match == null)
                    Positioned(
                      top: 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 3, offset: Offset(0, 1))],
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.auto_awesome, size: 14, color: Color(0xFFD98AA0)),
                          SizedBox(width: 6),
                          Text('Studio look when you save', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                        ]),
                      ),
                    ),
                ]),
              ),
              if (matches.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text('Is this your item?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 170,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _Choice(
                        imageUrl: _draft!['own_photo_url'] as String,
                        label: widget.source.product != null ? 'Shop photo' : 'My photo',
                        sub: 'Keep this one',
                        selected: _match == null,
                        onTap: () => setState(() => _match = null),
                      ),
                      for (final m in matches.take(6))
                        _Choice(
                          imageUrl: m['image_url'] as String,
                          label: m['shop'] as String? ?? 'Shop',
                          sub: m['price'] != null ? '${m['price']} ${m['currency'] ?? ''}' : (m['title'] as String? ?? ''),
                          selected: identical(_match, m),
                          onTap: () => setState(() => _match = m),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const Text('What is it?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
              const SizedBox(height: 6),
              Text(
                guess != null ? "We think it's ${guess.toLowerCase()}. Tap another if not." : 'Pick a category.',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categories)
                    Semantics(
                      button: true,
                      selected: _category == c,
                      child: GestureDetector(
                        onTap: () => setState(() => _category = c),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _category == c ? AppColors.blushSoft : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _category == c ? AppColors.text : AppColors.chipBorder,
                              width: _category == c ? 1.5 : 1,
                            ),
                          ),
                          child: Text(categoryLabels[c]!,
                              style: TextStyle(
                                  fontSize: 14, fontWeight: _category == c ? FontWeight.w600 : FontWeight.w500)),
                        ),
                      ),
                    ),
                ],
              ),
              if (colours.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Colours', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    for (final c in colours)
                      Container(
                        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                        decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(999)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: 16,
                            height: 16,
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
                  ],
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            onPressed: _category == null || _saving ? null : _save,
            child: _saving
                ? const Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                    SizedBox(width: 12),
                    Text('Making the studio look…'),
                  ])
                : const Text('Add to wardrobe', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.imageUrl,
    required this.label,
    required this.sub,
    required this.selected,
    required this.onTap,
  });
  final String imageUrl;
  final String label;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? AppColors.blushSoft : AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.text : AppColors.line, width: selected ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Center(child: Image.network(imageUrl, fit: BoxFit.contain))),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
