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
      final pending = ref.read(pendingAddProvider);
      if (pending != null) {
        ref.read(pendingAddProvider.notifier).set(null);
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
    final hasPhoto = ref.watch(pendingAddProvider) != null;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          tooltip: 'Back',
          onPressed: () => context.canPop() ? context.pop() : context.go('/welcome'),
        ),
      ),
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Text(widget.signUp ? 'Create your\naccount' : 'Welcome back',
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.8, height: 1.1)),
              const SizedBox(height: 10),
              Text(
                widget.signUp
                    ? (hasPhoto ? 'Save your first item and keep your wardrobe safe.' : 'Start your digital wardrobe.')
                    : 'Log in to see your wardrobe.',
                style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.4),
              ),
              if (hasPhoto && widget.signUp) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.blushSoft, borderRadius: BorderRadius.circular(18)),
                  child: const Row(children: [
                    Icon(Icons.auto_awesome, size: 20),
                    SizedBox(width: 10),
                    Expanded(child: Text('Your photo is ready. It goes into your wardrobe right after this.',
                        style: TextStyle(fontSize: 13, height: 1.4))),
                  ]),
                ),
              ],
              const SizedBox(height: 28),
              const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(hintText: 'you@example.com'),
              ),
              const SizedBox(height: 16),
              const Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: _password,
                obscureText: true,
                autofillHints: [widget.signUp ? AutofillHints.newPassword : AutofillHints.password],
                decoration: InputDecoration(hintText: widget.signUp ? 'At least 8 characters' : 'Your password'),
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: const Color(0xFFFDECEA), borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.error_outline, size: 18, color: Color(0xFFC0392B)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: const TextStyle(color: Color(0xFFC0392B), fontSize: 13))),
                  ]),
                ),
              ],
              const SizedBox(height: 28),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(widget.signUp ? 'Create account' : 'Log in', style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.pushReplacement(widget.signUp ? '/login' : '/signup'),
                child: Text(widget.signUp ? 'I already have an account' : 'Create a new account'),
              ),
              if (widget.signUp) ...[
                const SizedBox(height: 12),
                const Text('Your photos are stored in the EU and never shared.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
