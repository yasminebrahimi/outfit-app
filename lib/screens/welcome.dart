import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Icon(Icons.checkroom, size: 56, color: AppColors.accent),
              const SizedBox(height: 24),
              Text('Your whole wardrobe,\nin your pocket.', style: t.displaySmall, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                'Snap a piece of clothing and see it in a clean studio look. Plan outfits in seconds.',
                style: t.bodyLarge?.copyWith(color: AppColors.muted),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => context.push('/add'),
                child: const Text('Add your first item'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.push('/login'),
                child: const Text('I already have an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
