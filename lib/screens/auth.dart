import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';

/// Sign up or log in with email. Apple / Google sign-in come later.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.signUp});
  final bool signUp;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@')) return setState(() => _error = 'Enter a valid email.');
    if (password.length < 8) return setState(() => _error = 'Use at least 8 characters.');

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(apiProvider);
      widget.signUp ? await api.signup(email, password) : await api.login(email, password);
      if (!mounted) return;
      final pending = ref.read(pendingPhotoProvider);
      if (pending != null) {
        ref.read(pendingPhotoProvider.notifier).set(null);
        context.go('/add/review', extra: pending);
      } else {
        context.go('/home');
      }
    } on ApiError catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final hasPhoto = ref.watch(pendingPhotoProvider) != null;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(widget.signUp ? 'Create your account' : 'Welcome back', style: t.headlineMedium),
            const SizedBox(height: 8),
            Text(
              widget.signUp
                  ? (hasPhoto ? 'Save your first item and keep your wardrobe safe.' : 'Start your digital wardrobe.')
                  : 'Log in to see your wardrobe.',
              style: t.bodyLarge?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: [widget.signUp ? AutofillHints.newPassword : AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Password'),
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(widget.signUp ? 'Create account' : 'Log in'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.pushReplacement(widget.signUp ? '/login' : '/signup'),
              child: Text(widget.signUp ? 'I already have an account' : 'Create a new account'),
            ),
          ],
        ),
      ),
    );
  }
}
