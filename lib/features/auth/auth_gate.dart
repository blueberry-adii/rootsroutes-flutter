import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rootsroutes/core/constants/app_strings.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/http_auth_service.dart';
import '../../core/services/hydration_service.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/logo_painter.dart';
import '../../data/models/user_profile.dart';

/// Splash-ish gate that routes to the right place based on auth state.
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decideRoute());
  }

  Future<void> _decideRoute() async {
    // Probe the Node backend and cache the result. This drives whether the
    // rest of the app uses HTTP-backed services or falls back to in-memory
    // mocks — the UI never has to branch on this per-call.
    await ref.read(apiModeProvider.notifier).refresh();

    // If the backend is live and we already have a token from a previous
    // session, try to hydrate the user before we make a routing decision.
    final auth = ref.read(authServiceProvider);
    if (auth is HttpAuthService) {
      await auth.restore();
    }

    // If we have a signed-in user AND the backend is live, pull preferences
    // + trips + (later) notifications in parallel before revealing the app.
    // Falls through when offline — every step short-circuits.
    if (ref.read(currentUserProvider) != null) {
      await ref.read(hydrationServiceProvider).hydrateAll();
    }

    // Give the splash a beat to finish the entrance animation.
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final user = ref.read(currentUserProvider);
    if (user == null) {
      context.go(AppRoutes.signIn);
    } else if (user.role == UserRole.guide) {
      context.go(AppRoutes.guideDashboard);
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 40 * (1.0 - value)),
                child: child,
              ),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Padding(
                  padding: EdgeInsets.all(18),
                  child: CustomPaint(
                    painter: LogoPainter(),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Roots & Routes',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.appTagline,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 14,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: 120,
                height: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(1.5),
                  child: LinearProgressIndicator(
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

