import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shown wherever a network-backed request fails.
///
/// The frontend has no local mock fallback anymore — if the backend can't
/// be reached, this widget is what the user sees. Pair it with the
/// FutureProvider's `error` branch and call `ref.invalidate(...)` in
/// `onRetry` to re-run the request.
class NetworkErrorRetry extends StatelessWidget {
  final String? title;
  final String? message;
  final VoidCallback onRetry;
  final bool compact;

  const NetworkErrorRetry({
    super.key,
    required this.onRetry,
    this.title,
    this.message,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    final titleText = title ?? "It seems you aren't connected";
    final bodyText = message ??
        "We're having trouble reaching the server right now. Check your connection and try again.";

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(compact ? 10 : 14),
          decoration: BoxDecoration(
            color: rr.risk.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.cloud_off_rounded,
            color: rr.risk,
            size: compact ? 22 : 30,
          ),
        ),
        SizedBox(height: compact ? 8 : 14),
        Text(
          titleText,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: compact ? 14 : 16,
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            bodyText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: rr.textSecondary,
              fontSize: compact ? 12 : 13,
              height: 1.4,
            ),
          ),
        ),
        SizedBox(height: compact ? 10 : 16),
        TextButton.icon(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: scheme.primary,
          ),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Try again'),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 12 : 24),
      child: Center(child: content),
    );
  }
}

/// Loading placeholder — a centered progress spinner with an optional
/// caption. Pair with FutureProvider's `loading` branch.
class NetworkLoading extends StatelessWidget {
  final String? label;
  final bool compact;
  const NetworkLoading({super.key, this.label, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 12 : 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: compact ? 20 : 26,
              height: compact ? 20 : 26,
              child: const CircularProgressIndicator(strokeWidth: 2.4),
            ),
            if (label != null) ...[
              SizedBox(height: compact ? 8 : 12),
              Text(label!,
                  style: TextStyle(
                    color: context.rr.textSecondary,
                    fontSize: compact ? 12 : 13,
                  )),
            ],
          ],
        ),
      ),
    );
  }
}
