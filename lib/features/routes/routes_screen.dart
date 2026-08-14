import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/route_option.dart';
import '../../data/models/trip.dart';

class RoutesScreen extends ConsumerStatefulWidget {
  final Trip trip;
  const RoutesScreen({super.key, required this.trip});

  @override
  ConsumerState<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends ConsumerState<RoutesScreen> {
  late RouteOption _selected;
  late List<RouteOption> _options;
  bool _refreshingFromServer = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    _selected = widget.trip.itinerary.primaryRoute;
    _options = [
      widget.trip.itinerary.primaryRoute,
      ...widget.trip.itinerary.alternativeRoutes,
    ];
    // If we're online, replace the mock-ranked list with the backend's
    // AI-ranked list for this trip. The initial mock list stays visible
    // during the fetch so there's no empty flash.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshFromServer());
  }

  Future<void> _refreshFromServer() async {
    final http = ref.read(httpRouteServiceProvider);
    if (http == null || widget.trip.id.isEmpty) return;
    setState(() {
      _refreshingFromServer = true;
      _serverError = null;
    });
    try {
      final ranked = await http.rankForTrip(
        tripId: widget.trip.id,
        preference: widget.trip.request.routePreference,
      );
      if (!mounted || ranked.isEmpty) return;
      setState(() {
        _options = ranked;
        _selected = ranked.first;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _serverError = 'Using local ranking — server ranking unavailable.');
    } finally {
      if (mounted) setState(() => _refreshingFromServer = false);
    }
  }

  List<RouteOption> get _allOptions => _options;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Routes'),
      ),
      body: Column(
        children: [
          _MapPlaceholder(trip: widget.trip, route: _selected),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Row(
                  children: [
                    Text(
                      '${_allOptions.length} route options',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    if (_refreshingFromServer) ...[
                      const SizedBox(width: 10),
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                    const Spacer(),
                    TagChip(
                      label: 'AI-ranked',
                      icon: Icons.auto_awesome,
                      background: AppColors.accentSoft,
                      foreground: AppColors.accent,
                    ),
                  ],
                ),
                if (_serverError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _serverError!,
                    style: TextStyle(
                        color: context.rr.textMuted, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 12),
                ..._allOptions.map((r) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _RouteTile(
                        route: r,
                        selected: r.id == _selected.id,
                        onTap: () => setState(() => _selected = r),
                      ),
                    )),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.oceanSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppColors.ocean, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Actual road/rail data comes from your maps provider. AI only re-ranks; it never invents routes.',
                          style:
                              TextStyle(color: AppColors.ocean, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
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
          CustomPaint(painter: _RoutePainter(), size: Size.infinite),
          Positioned(
            left: 20,
            top: 20,
            child: _MapPin(label: trip.request.origin, color: AppColors.primary),
          ),
          Positioned(
            right: 20,
            bottom: 20,
            child: _MapPin(
                label: trip.request.destination, color: AppColors.accent),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: TagChip(
              label:
                  '${route.mode.label} · ${(route.distanceKm).toStringAsFixed(0)} km',
              background: Colors.white.withValues(alpha: 0.9),
              foreground: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  final String label;
  final Color color;
  const _MapPin({required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      ],
    );
  }
}

class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.1, size.height * 0.15)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.4,
        size.width * 0.55,
        size.height * 0.2,
        size.width * 0.9,
        size.height * 0.85,
      );
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RouteTile extends StatelessWidget {
  final RouteOption route;
  final bool selected;
  final VoidCallback onTap;
  const _RouteTile(
      {required this.route, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return RRCard(
      onTap: onTap,
      color: selected ? AppColors.primarySoft : AppColors.surface,
      border: Border.all(
        color: selected ? AppColors.primary : AppColors.divider,
        width: selected ? 1.4 : 1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_icon(route.mode),
                  color:
                      selected ? AppColors.primary : AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  route.mode.label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              TagChip(
                label: 'Score ${route.routeScore}',
                background: selected ? Colors.white : AppColors.primarySoft,
                foreground: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _Stat(icon: Icons.timer, value: _fmtDur(route.totalDuration)),
              _Stat(
                  icon: Icons.currency_rupee,
                  value: formatInr(route.totalCostInr)),
              _Stat(
                  icon: Icons.straighten,
                  value: '${route.distanceKm.toStringAsFixed(0)} km'),
              _Stat(
                  icon: Icons.shield_outlined,
                  value: 'Safety ${route.safetyScore}'),
            ],
          ),
          const SizedBox(height: 12),
          ...route.legs.map((leg) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: context.rr.surfaceAlt,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Icon(_legIcon(leg.mode),
                          size: 14, color: context.rr.textSecondary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${leg.from} → ${leg.to}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                          if (leg.note != null)
                            Text(leg.note!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: context.rr.textSecondary,
                                    fontSize: 11)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_fmtDur(leg.duration)} · ${formatInr(leg.costInr)}',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          fontSize: 11,
                          color: context.rr.textSecondary,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  IconData _icon(RouteMode m) => switch (m) {
        RouteMode.fastest => Icons.bolt,
        RouteMode.cheapest => Icons.currency_rupee,
        RouteMode.scenic => Icons.landscape,
        RouteMode.safetyFocused => Icons.shield,
        RouteMode.balanced => Icons.balance,
      };

  IconData _legIcon(String mode) => switch (mode) {
        'train' => Icons.train,
        'bus' => Icons.directions_bus,
        'flight' => Icons.flight,
        'taxi' => Icons.local_taxi,
        'auto' => Icons.electric_rickshaw,
        'walk' => Icons.directions_walk,
        _ => Icons.directions,
      };
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  const _Stat({required this.icon, required this.value});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: context.rr.textSecondary),
        const SizedBox(width: 4),
        Text(value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

String _fmtDur(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h == 0) return '${m}m';
  return '${h}h ${m}m';
}
