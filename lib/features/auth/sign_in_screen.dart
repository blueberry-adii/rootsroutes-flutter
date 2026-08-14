import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/hydration_service.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/logo_painter.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/api/friendly_errors.dart';
import '../../data/models/user_profile.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});
  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController(text: 'traveler@rootsroutes.app');
  final _password = TextEditingController(text: 'demo1234');
  final _form = GlobalKey<FormState>();
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await ref.read(authServiceProvider).signInWithEmail(
            email: _email.text.trim(),
            password: _password.text,
          );
      // Pull server-side state (prefs, trips, …) before we reveal the home
      // screen. Silently no-ops when offline.
      ref.read(hydrationServiceProvider).reset();
      await ref.read(hydrationServiceProvider).hydrateAll();
      if (!mounted) return;
      if (user.role == UserRole.guide) {
        context.go(AppRoutes.guideDashboard);
      } else {
        context.go(AppRoutes.home);
      }
    } catch (e) {
      setState(() => _error = friendlyError(e, fallback: 'Sign in failed.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: CustomPaint(
                      painter: LogoPainter(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Welcome back',
                    style: Theme.of(context).textTheme.displayMedium),
                const SizedBox(height: 6),
                const Text(
                  'Sign in to plan safer, more personal trips.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) =>
                      v != null && v.contains('@') ? null : 'Enter a valid email',
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) => v != null && v.length >= 4 ? null : 'Min 4 chars',
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppColors.risk)),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Sign in',
                  onPressed: _submit,
                  loading: _loading,
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => context.push(AppRoutes.signUp),
                    child: const Text('New here? Create an account'),
                  ),
                ),
                const SizedBox(height: 8),
                const _DemoHint(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoHint extends StatelessWidget {
  const _DemoHint();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.oceanSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.ocean),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Demo build — any email + 4+ char password works.',
              style: TextStyle(color: AppColors.ocean, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
