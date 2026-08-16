import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/route_option.dart';
import '../../data/models/trip.dart';

/// Fetches AI-ranked routes for the trip from the backend. Loading spinner
/// while in-flight, [NetworkErrorRetry] on failure.
final _rankedRoutesProvider =
    FutureProvider.family<List<RouteOption>, Trip>((ref, trip) {
  final http = ref.watch(httpRouteServiceProvider);
  return http.rankForTrip(
    tripId: trip.id,
    preference: trip.request.routePreference,
  );
});

class RoutesScreen extends ConsumerStatefulWidget {
  final Trip trip;
  const RoutesScreen({super.key, required this.trip});

  @override
  ConsumerState<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends ConsumerState<RoutesScreen> {
  RouteOption? _selected;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_rankedRoutesProvider(widget.trip));
    return Scaffold(
      appBar: AppBar(title: const Text('Routes')),
      body: async.when(
        loading: () => const NetworkLoading(label: 'Ranking routes…'),
        error: (_, _) => NetworkErrorRetry(
          onRetry: () => ref.invalidate(_rankedRoutesProvider(widget.trip)),
        ),
        data: (options) {
          if (options.isEmpty) {
            return NetworkErrorRetry(
              title: 'No route options yet',
              message:
                  "We couldn't get any route options back from the server.",
              onRetry: () => ref.invalidate(_rankedRoutesProvider(widget.trip)),
            );
          }
          final selected = _selected != null &&
                  options.any((o) => o.id == _selected!.id)
              ? _selected!
              : options.first;
          return Column(
            children: [
              _MapPlaceholder(trip: widget.trip, route: selected),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Row(
                      children: [
                        Text(
                          '${options.length} route options',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        const Spacer(),
                        TagChip(
                          label: 'AI-ranked',
                          icon: Icons.auto_awesome,
                          background: context.rr.accentSoft,
                          foreground: context.rr.accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...options.map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _RouteTile(
                            route: r,
                            selected: r.id == selected.id,
                            onTap: () => setState(() => _selected = r),
                          ),
                        )),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.rr.oceanSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: context.rr.ocean, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Actual road/rail data comes from your maps provider. AI only re-ranks; it never invents routes.',
                              style: TextStyle(
                                  color: context.rr.ocean, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  final Trip trip;
  final RouteOption route;
  const _MapPlaceholder({required this.trip, required this.route});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFDDEEDF), Color(0xFFB8DAE1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.map_outlined,
                    size: 64, color: context.rr.textSecondary),
                const SizedBox(height: 8),
                Text('${trip.request.origin} → ${trip.request.destination}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Map preview (${route.mode.name})',
                    style: TextStyle(
                        color: context.rr.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteTile extends StatelessWidget {
  final RouteOption route;
  final bool selected;
  final VoidCallback onTap;
  const _RouteTile({
    required this.route,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      onTap: onTap,
      color: selected ? context.rr.primarySoft : null,
      border: Border.all(
        color: selected ? scheme.primary : context.rr.divider,
        width: selected ? 1.4 : 1,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_iconFor(route.mode), color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_labelFor(route.mode),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              TagChip(
                label: 'Score ${route.routeScore}',
                background: context.rr.accentSoft,
                foreground: context.rr.accent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              _iconLabel(context, Icons.timer_outlined,
                  _fmtDuration(route.totalDuration)),
              _iconLabel(
                  context, Icons.currency_rupee, formatInr(route.totalCostInr)),
              _iconLabel(context, Icons.route_outlined,
                  '${route.distanceKm.toStringAsFixed(0)} km'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconLabel(BuildContext context, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: context.rr.textSecondary),
        const SizedBox(width: 4),
        Text(text,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }

  IconData _iconFor(RouteMode m) => switch (m) {
        RouteMode.fastest => Icons.speed,
        RouteMode.cheapest => Icons.savings_outlined,
        RouteMode.scenic => Icons.landscape_outlined,
        RouteMode.safetyFocused => Icons.shield_outlined,
        RouteMode.balanced => Icons.balance,
      };

  String _labelFor(RouteMode m) => switch (m) {
        RouteMode.fastest => 'Fastest',
        RouteMode.cheapest => 'Cheapest',
        RouteMode.scenic => 'Scenic',
        RouteMode.safetyFocused => 'Safety-focused',
        RouteMode.balanced => 'Balanced',
      };

  String _fmtDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }
}
