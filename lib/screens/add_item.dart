import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../theme.dart';
import 'bulk_add.dart' show maxBulk;

class AddItemScreen extends ConsumerWidget {
  const AddItemScreen({super.key});

  Future<void> _pick(BuildContext context, WidgetRef ref, ImageSource source) async {
    // maxWidth makes iOS convert HEIC to JPEG and keeps uploads small
    final photo = await ImagePicker().pickImage(source: source, maxWidth: 2048, imageQuality: 90);
    if (photo == null || !context.mounted) return;
    _continue(context, ref, AddSource.photo(photo.path));
  }

  Future<void> _pasteLink(BuildContext context, WidgetRef ref) async {
    final url = await showDialog<String>(context: context, builder: (_) => const LinkDialog());
    if (url == null || url.isEmpty || !context.mounted) return;
    context.pushReplacement('/add/shop', extra: url); // she taps the photo there
  }

  /// Gallery: one photo = the normal review; several = add them all at once.
  Future<void> _pickMany(BuildContext context, WidgetRef ref) async {
    final photos = await ImagePicker().pickMultiImage(maxWidth: 2048, imageQuality: 90, limit: maxBulk);
    if (photos.isEmpty || !context.mounted) return;
    if (photos.length == 1 || !ref.read(authProvider).loggedIn) {
      // logged out: quick start with the first one, then sign up
      _continue(context, ref, AddSource.photo(photos.first.path));
    } else {
      context.pushReplacement('/add/bulk', extra: [for (final p in photos) p.path]);
    }
  }

  void _continue(BuildContext context, WidgetRef ref, AddSource source) {
    if (ref.read(authProvider).loggedIn) {
      context.pushReplacement('/add/review', extra: source);
    } else {
      // Quick start: keep it, make the account, then upload it.
      ref.read(pendingAddProvider.notifier).set(source);
      context.pushReplacement('/signup');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Close', onPressed: () => context.pop()),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            const Text('Add an item',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
            const SizedBox(height: 6),
            const Text('One piece of clothing at a time. We cut it out and make the studio look for you.',
                style: TextStyle(fontSize: 15, color: AppColors.muted, height: 1.4)),
            const SizedBox(height: 28),
            _Option(
              icon: Icons.photo_camera_outlined,
              title: 'Take a photo',
              subtitle: 'Lay it flat or hang it up, in good light',
              big: true,
              onTap: () => _pick(context, ref, ImageSource.camera),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _Option(
                  icon: Icons.photo_library_outlined,
                  title: 'From photos',
                  subtitle: 'Pick up to $maxBulk at once',
                  onTap: () => _pickMany(context, ref),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Option(
                  icon: Icons.storefront_outlined,
                  title: 'From a shop',
                  subtitle: 'Paste a product link',
                  onTap: () => _pasteLink(context, ref),
                ),
              ),
            ]),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18)),
              child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.lightbulb_outline, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Tip: a plain background and the whole piece in view give the cleanest studio look.',
                      style: TextStyle(fontSize: 13, height: 1.45)),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.title, required this.subtitle, this.onTap, this.big = false});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: big ? 56 : 44,
      height: big ? 56 : 44,
      decoration: BoxDecoration(color: big ? AppColors.blush : Colors.white, shape: BoxShape.circle),
      child: Icon(icon, size: big ? 28 : 22, color: AppColors.text),
    );
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontSize: big ? 18 : 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 2),
      Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
    ]);
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: big ? AppColors.blushSoft : AppColors.card,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: big
                ? Row(children: [
                    iconBox,
                    const SizedBox(width: 16),
                    Expanded(child: text),
                    const Icon(Icons.arrow_forward),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    iconBox,
                    const SizedBox(height: 24),
                    text,
                  ]),
          ),
        ),
      ),
    );
  }
}

class LinkDialog extends StatefulWidget {
  const LinkDialog({super.key});

  @override
  State<LinkDialog> createState() => LinkDialogState();
}

class LinkDialogState extends State<LinkDialog> {
  final _url = TextEditingController();

  @override
  void initState() {
    super.initState();
    // If a link is already copied, fill it in.
    Clipboard.getData(Clipboard.kTextPlain).then((d) {
      final text = d?.text?.trim() ?? '';
      if (mounted && _url.text.isEmpty && text.startsWith('http')) _url.text = text;
    });
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Paste a shop link', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      content: TextField(
        controller: _url,
        autofocus: true,
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          hintText: 'https://www.zara.com/…',
          suffixIcon: IconButton(
            tooltip: 'Paste',
            icon: const Icon(Icons.content_paste),
            onPressed: () async {
              final d = await Clipboard.getData(Clipboard.kTextPlain);
              if (d?.text != null) _url.text = d!.text!.trim();
            },
          ),
        ),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () => Navigator.pop(context, _url.text.trim()),
          child: const Text('Open'),
        ),
      ],
    );
  }
}
