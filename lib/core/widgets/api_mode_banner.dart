import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/api_availability.dart';
import '../services/providers.dart';
import '../theme/app_theme.dart';

/// Small pill you can drop into any screen to show whether the app is
/// talking to the real Node backend or running against in-memory mocks.
///
/// Tapping it re-probes /health so the user can flip modes as the server
/// comes up mid-session.
class ApiModeBanner extends ConsumerWidget {
  const ApiModeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(apiModeProvider);
    final rr = context.rr;
    // Read the underlying probe (not a state — no rebuild needed) for the
    // version string reported by /health.
    final version = ref.read(apiAvailabilityProvider).version;

    final (icon, label, color) = switch (mode) {
      ApiMode.live => (
        Icons.cloud_done_outlined,
        version == null ? 'Live backend' : 'Live · v$version',
        rr.safe,
      ),
      ApiMode.offline => (
        Icons.cloud_off_outlined,
        'Offline demo · using local mocks',
        rr.caution,
      ),
      ApiMode.forcedMock => (
        Icons.science_outlined,
        'Demo mode · mocks forced',
        rr.ocean,
      ),
      ApiMode.unknown => (
        Icons.wifi_find,
        'Checking backend…',
        rr.textMuted,
      ),
    };

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => ref.read(apiModeProvider.notifier).refresh(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
