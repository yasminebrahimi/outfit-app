import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../theme.dart';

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
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Add an item')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Take a photo of one piece of clothing, or choose a screenshot from a shop.',
                  style: t.bodyLarge?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 32),
              _Option(
                icon: Icons.photo_camera_outlined,
                title: 'Take a photo',
                subtitle: 'Lay it flat or hang it up, in good light',
                onTap: () => _pick(context, ref, ImageSource.camera),
              ),
              const SizedBox(height: 12),
              _Option(
                icon: Icons.photo_library_outlined,
                title: 'Choose from photos',
                subtitle: 'Your photos or a shop screenshot',
                onTap: () => _pick(context, ref, ImageSource.gallery),
              ),
              const SizedBox(height: 12),
              _Option(
                icon: Icons.link,
                title: 'Paste a shop link',
                subtitle: 'Copy the product page link from any shop',
                onTap: () => _pasteLink(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.title, required this.subtitle, this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Icon(icon, color: AppColors.accent),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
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
      title: const Text('Paste a shop link'),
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
        TextButton(onPressed: () => Navigator.pop(context, _url.text.trim()), child: const Text('Add')),
      ],
    );
  }
}
