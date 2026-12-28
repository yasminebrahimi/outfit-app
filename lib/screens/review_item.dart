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
      appBar: AppBar(title: const Text('New item')),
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
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (matches.isNotEmpty) ...[
          Text('Is this your item?', style: t.titleLarge),
          const SizedBox(height: 4),
          Text('Pick a shop photo, or keep your own.', style: t.bodyMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 12),
        ],
        SizedBox(
          height: 200,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _Choice(
                imageUrl: _draft!['own_photo_url'] as String,
                label: (_draft!['product'] as Map?)?['brand'] as String? ??
                    (widget.source.product != null ? 'Shop photo' : 'My photo'),
                sub: ((_draft!['product'] as Map?)?['name'] as String?) ?? 'Studio look added',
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
        const SizedBox(height: 28),
        Text('What is it?', style: t.titleLarge),
        if (categoryLabels[_draft!['suggested_category']] != null) ...[
          const SizedBox(height: 4),
          Text("We think it's ${categoryLabels[_draft!['suggested_category']]!.toLowerCase()}. Tap another if not.",
              style: t.bodyMedium?.copyWith(color: AppColors.muted)),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in categories)
              ChoiceChip(
                label: Text(categoryLabels[c]!),
                selected: _category == c,
                onSelected: (_) => setState(() => _category = c),
              ),
          ],
        ),
        const SizedBox(height: 32),
        FilledButton(
          onPressed: _category == null || _saving ? null : _save,
          child: _saving
              ? const Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 12),
                  Text('Making the studio look…'),
                ])
              : const Text('Add to wardrobe'),
        ),
      ],
    );
  }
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
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 2 : 1),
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
