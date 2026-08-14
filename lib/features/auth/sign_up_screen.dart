import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/hydration_service.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/api/api_exception.dart';
import '../../data/api/friendly_errors.dart';
import '../../data/models/user_profile.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});
  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController(text: '+91');
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  UserRole _role = UserRole.traveler;
  bool _loading = false;
  String? _error;

  static final _e164 = RegExp(r'^\+[1-9]\d{1,14}$');

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).signUpWithEmail(
            email: _email.text.trim(),
            password: _password.text,
            name: _name.text.trim(),
            role: _role,
            phone: _phone.text.trim(),
          );
      // Fresh account — nothing to hydrate from the server, but reset the
      // flag so a later flip to a different account rehydrates.
      ref.read(hydrationServiceProvider).reset();
      if (!mounted) return;
      if (_role == UserRole.guide) {
        context.go(AppRoutes.guideDashboard);
      } else {
        context.go(AppRoutes.onboarding);
      }
    } on ApiException catch (e) {
      setState(() => _error = friendlyError(e));
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create your account',
                    style: Theme.of(context).textTheme.displayMedium),
                const SizedBox(height: 6),
                const Text(
                  'Who are you?',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _RoleCard(
                        title: 'Traveler',
                        icon: Icons.explore_outlined,
                        selected: _role == UserRole.traveler,
                        onTap: () => setState(() => _role = UserRole.traveler),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _RoleCard(
                        title: 'Local Guide',
                        icon: Icons.handshake_outlined,
                        selected: _role == UserRole.guide,
                        onTap: () => setState(() => _role = UserRole.guide),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => v != null && v.trim().isNotEmpty ? null : 'Required',
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone (E.164, e.g. +919876543210)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) => v != null && _e164.hasMatch(v.trim())
                      ? null
                      : 'Include country code, e.g. +919876543210',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password (min 6)',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) => v != null && v.length >= 6 ? null : 'Min 6 chars',
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppColors.risk)),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Create account',
                  onPressed: _submit,
                  loading: _loading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon,
                color: selected ? AppColors.primary : AppColors.textSecondary,
                size: 26),
            const SizedBox(height: 12),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
