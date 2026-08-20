import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/launchers.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/safety_pill.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/itinerary.dart';
import '../../data/models/route_option.dart';
import '../../data/models/trip.dart';

class TripResultScreen extends ConsumerWidget {
  final Trip trip;
  const TripResultScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final it = trip.itinerary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your journey'),
        actions: [
          IconButton(
            tooltip: 'Share trip',
            onPressed: () async {
              await Launchers.copy(_formatShareText(trip));
              ref.read(notificationsProvider.notifier).push(
                    category: AppNotificationCategory.trip,
                    title: 'Trip copied to clipboard',
                    body:
                        'Paste it into WhatsApp or Messages to share with your travel buddies.',
                  );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Trip summary copied to clipboard.')),
              );
            },
            icon: const Icon(Icons.ios_share),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          _HeroCard(trip: trip),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Why we recommended this trip'),
          _ExplanationsCard(reasons: it.explanations),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Recommended route'),
          _RouteCard(trip: trip),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Recommended places'),
          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: it.recommendedPlaces.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final p = it.recommendedPlaces[i];
                return SizedBox(
                  width: 180,
                  child: RRCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NetworkImageBox(
                          url: p.imageUrl,
                          height: 110,
                          width: double.infinity,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20)),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 14)),
                              const SizedBox(height: 2),
                              Text('${p.category} · ${p.bestTime}',
                                  style: TextStyle(
                                      color: context.rr.textSecondary,
                                      fontSize: 11)),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(Icons.star,
                                      color: context.rr.accent, size: 12),
                                  const SizedBox(width: 3),
                                  Text(p.rating.toStringAsFixed(1),
                                      style: const TextStyle(fontSize: 12)),
                                  const SizedBox(width: 8),
                                  Text(
                                      '${p.visitDuration.inMinutes ~/ 60}h ${p.visitDuration.inMinutes % 60}m',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: context.rr.textSecondary)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Where you\'ll stay'),
          _StayCard(trip: trip),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Your local guide'),
          _GuideCard(trip: trip),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Local experiences'),
          ...it.recommendedExperiences.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RRCard(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    NetworkImageBox(
                      url: e.imageUrl,
                      width: 70,
                      height: 70,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('${e.category} · ${e.provider}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: context.rr.textSecondary)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              TagChip(
                                label: 'Roots ${e.rootsScore}',
                                background: context.rr.rootsSoft,
                                foreground: context.rr.roots,
                              ),
                              const SizedBox(width: 6),
                              Text(formatInr(e.priceInr),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        color: context.rr.surface,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push(AppRoutes.routes, extra: trip),
                  icon: const Icon(Icons.route),
                  label: const Text('View routes'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ref.read(activeTripProvider.notifier).state = trip;
                    context.push(AppRoutes.itinerary, extra: trip);
                  },
                  icon: const Icon(Icons.event_note_outlined),
                  label: const Text('Itinerary'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final Trip trip;
  const _HeroCard({required this.trip});
  @override
  Widget build(BuildContext context) {
    final it = trip.itinerary;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${it.destination.toUpperCase()} · ${it.durationDays}-DAY JOURNEY',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your ${it.destination} journey',
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 26),
          ),
          const SizedBox(height: 6),
          Text(
            '${formatDateRange(it.startDate, it.endDate)} · ${it.travellers} traveller${it.travellers == 1 ? '' : 's'}',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeroStat(
                label: 'Estimated',
                value: formatInr(it.estimatedBudgetInr),
              ),
              _HeroStat(
                label: 'Route score',
                value: '${it.routeScore}/100',
              ),
              _HeroStat(
                label: 'Roots score',
                value: '${it.rootsScore}/100',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SafetyPill(level: it.safetyIndicator),
              TagChip(
                label: '${it.alternativeRoutes.length} alt routes',
                background: Colors.white.withValues(alpha: 0.2),
                foreground: Colors.white,
              ),
              if (it.source == 'ml-v1')
                TagChip(
                  label: 'AI-planned',
                  icon: Icons.auto_awesome,
                  background: Colors.white.withValues(alpha: 0.2),
                  foreground: Colors.white,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  const _HeroStat({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ExplanationsCard extends StatelessWidget {
  final List<String> reasons;
  const _ExplanationsCard({required this.reasons});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in reasons)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: scheme.primary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(r,
                        style: const TextStyle(
                            fontSize: 14, height: 1.4)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  final Trip trip;
  const _RouteCard({required this.trip});
  @override
  Widget build(BuildContext context) {
    final r = trip.itinerary.primaryRoute;
    final scheme = Theme.of(context).colorScheme;
    final rr = context.rr;
    if (r == null) {
      return RRCard(
        onTap: () => context.push(AppRoutes.routes, extra: trip),
        child: Row(
          children: [
            Icon(Icons.route_outlined, color: rr.textMuted),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Open route options',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.chevron_right, color: rr.textMuted),
          ],
        ),
      );
    }
    return RRCard(
      onTap: () => context.push(AppRoutes.routes, extra: trip),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: rr.oceanSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.route, color: rr.ocean),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.mode.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(
                      '${trip.request.origin} → ${trip.request.destination}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: rr.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TagChip(
                label: 'Score ${r.routeScore}',
                background: context.rr.primarySoft,
                foreground: scheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              _MiniStat(icon: Icons.timer, label: _fmtDuration(r.totalDuration)),
              _MiniStat(
                  icon: Icons.currency_rupee,
                  label: formatInr(r.totalCostInr)),
              _MiniStat(
                  icon: Icons.straighten,
                  label: '${r.distanceKm.toStringAsFixed(0)} km'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MiniStat({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: context.rr.textSecondary),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _StayCard extends StatelessWidget {
  final Trip trip;
  const _StayCard({required this.trip});
  @override
  Widget build(BuildContext context) {
    final s = trip.itinerary.recommendedStay;
    if (s == null) {
      return RRCard(
        onTap: () => context.push(AppRoutes.stays),
        child: Row(
          children: [
            Icon(Icons.hotel_outlined,
                color: context.rr.textSecondary),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Browse stays',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.chevron_right,
                color: context.rr.textSecondary),
          ],
        ),
      );
    }
    return RRCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push(AppRoutes.stays),
      child: SizedBox(
        height: 110,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NetworkImageBox(
              url: s.imageUrl,
              width: 110,
              height: 110,
              borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(20)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                        ),
                        if (s.isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified,
                              color: AppColors.primary, size: 18),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(s.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.rr.textSecondary, fontSize: 12)),
                    const Spacer(),
                    Row(
                      children: [
                        Text('${formatInr(s.pricePerNightInr)}/night',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Row(children: [
                          Icon(Icons.star,
                              size: 14, color: context.rr.accent),
                          const SizedBox(width: 3),
                          Text(s.rating.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 12)),
                        ]),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final Trip trip;
  const _GuideCard({required this.trip});
  @override
  Widget build(BuildContext context) {
    final m = trip.itinerary.recommendedGuide;
    if (m == null) {
      return RRCard(
        onTap: () => context.push(AppRoutes.guidesTab),
        child: Row(
          children: [
            Icon(Icons.handshake_outlined,
                color: context.rr.textSecondary),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Browse local guides',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.chevron_right,
                color: context.rr.textSecondary),
          ],
        ),
      );
    }
    final g = m.guide;
    return RRCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push(AppRoutes.guideDetail, extra: g),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                NetworkImageBox(
                  url: g.photoUrl,
                  width: 64,
                  height: 64,
                  borderRadius: BorderRadius.circular(999),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(g.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16)),
                          ),
                          if (g.isVerified) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.verified,
                                color: Theme.of(context).colorScheme.primary,
                                size: 16),
                          ],
                        ],
                      ),
                      Text('Local guide · ${g.location}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: context.rr.textSecondary,
                              fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(g.languages.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _MatchBadge(percent: m.matchPercent),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: m.reasons
                  .take(4)
                  .map((r) => TagChip(
                        label: r,
                        icon: Icons.check_circle_outline,
                        background: context.rr.primarySoft,
                        foreground: AppColors.primary,
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchBadge extends StatelessWidget {
  final int percent;
  const _MatchBadge({required this.percent});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: context.rr.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('AI match',
              style: TextStyle(
                  fontSize: 10,
                  color: context.rr.accent.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w700)),
          Text('$percent%',
              style: TextStyle(
                  color: context.rr.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 18)),
        ],
      ),
    );
  }
}

String _formatShareText(Trip trip) {
  final it = trip.itinerary;
  final buf = StringBuffer()
    ..writeln('🌿 My Roots & Routes trip')
    ..writeln('${it.origin} → ${it.destination}')
    ..writeln(
        '${formatDateRange(it.startDate, it.endDate)} · ${it.durationDays} days')
    ..writeln('Estimated: ${formatInr(it.estimatedBudgetInr)}')
    ..writeln(
        'Route score ${it.routeScore}/100 · Safety ${it.safetyIndicator.label} · Roots ${it.rootsScore}/100')
    ..writeln('');
  final g = it.recommendedGuide;
  if (g != null) {
    buf.writeln('Guide: ${g.guide.name} (${g.matchPercent}% match)');
  }
  final s = it.recommendedStay;
  if (s != null) buf.writeln('Stay: ${s.name}');
  buf.writeln('');
  buf.writeln('Highlights:');
  for (final p in it.recommendedPlaces.take(5)) {
    buf.writeln('  • ${p.name} — ${p.bestTime}');
  }
  return buf.toString();
}

String _fmtDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h == 0) return '${m}m';
  return '${h}h ${m}m';
}
