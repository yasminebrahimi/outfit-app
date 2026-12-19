import 'package:flutter/material.dart';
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

    if (ref.read(authProvider).loggedIn) {
      context.pushReplacement('/add/review', extra: photo.path);
    } else {
      // Quick start: keep the photo, make the account, then upload it.
      ref.read(pendingPhotoProvider.notifier).set(photo.path);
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
                subtitle: 'Coming soon',
                onTap: null,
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
