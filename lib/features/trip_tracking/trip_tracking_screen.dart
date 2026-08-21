import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/safety_pill.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/itinerary.dart';
import '../../data/models/trip.dart';

class TripTrackingScreen extends ConsumerWidget {
  final Trip trip;
  const TripTrackingScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final it = trip.itinerary;
    // Determine current day + next unvisited activity for demo.
    final today = DateTime.now();
    int currentDayIdx = 0;
    for (int i = 0; i < it.days.length; i++) {
      if (!it.days[i].date.isAfter(today)) currentDayIdx = i;
    }
    final day = it.days[currentDayIdx];
    final nextActivity = day.activities.firstWhere(
      (a) => !a.visited,
      orElse: () => day.activities.last,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active journey'),
        actions: [
          IconButton(
            onPressed: () async {
              final completed = trip.copyWith(status: TripStatus.completed);
              ref.read(activeTripProvider.notifier).state = null;
              ref.read(tripsProvider.notifier).state = ref
                  .read(tripsProvider)
                  .map((t) => t.id == completed.id ? completed : t)
                  .toList();
              await ref.read(tripRepositoryProvider).update(completed);
              if (context.mounted) {
                context.pushReplacement(AppRoutes.review, extra: completed);
              }
            },
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'End trip',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _JourneyHero(trip: trip, currentDayIdx: currentDayIdx),
          const SizedBox(height: 20),
          _NextStopCard(activity: nextActivity),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.event_note_outlined,
                  label: 'Itinerary',
                  onTap: () =>
                      context.push(AppRoutes.itinerary, extra: trip),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickAction(
                  icon: Icons.route_outlined,
                  label: 'Route',
                  onTap: () => context.push(AppRoutes.routes, extra: trip),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.chat_outlined,
                  label: 'Guide',
                  onTap: () async {
                    final g = trip.itinerary.recommendedGuide?.guide;
                    if (g == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('No guide on this trip yet.')),
                      );
                      return;
                    }
                    if (g.userId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Guide isn\'t on the messaging network yet.')),
                      );
                      return;
                    }
                    final convo = await ref
                        .read(messagesRepoProvider)
                        .openConversation(g.userId);
                    if (!context.mounted) return;
                    if (convo == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Couldn't start conversation.")),
                      );
                      return;
                    }
                    context.push(AppRoutes.chat, extra: convo);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickAction(
                  icon: Icons.shield_outlined,
                  label: 'Safety',
                  onTap: () => context.push(AppRoutes.safetyTab),
                  color: context.rr.safe,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SectionHeader(
              title: 'Today · ${formatShortDate(day.date)}',
              subtitle: '${day.activities.length} activities · ${formatInr(day.dayCost)}'),
          ...day.activities.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RRCard(
                child: Row(
                  children: [
                    Text(formatTime(a.time),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(a.title,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: a.visited
                                  ? context.rr.textMuted
                                  : context.rr.textPrimary,
                              decoration: a.visited
                                  ? TextDecoration.lineThrough
                                  : null)),
                    ),
                    if (a.visited)
                      const Icon(Icons.check_circle,
                          color: AppColors.primary, size: 18)
                    else
                      Icon(Icons.chevron_right,
                          color: context.rr.textMuted),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JourneyHero extends StatelessWidget {
  final Trip trip;
  final int currentDayIdx;
  const _JourneyHero({required this.trip, required this.currentDayIdx});
  @override
  Widget build(BuildContext context) {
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
          const Text(
            'YOUR ACTIVE JOURNEY',
            style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(trip.request.destination,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700)),
          Text(
            'Day ${currentDayIdx + 1} of ${trip.itinerary.durationDays}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          const SafetyPill(level: SafetyIndicator.high),
        ],
      ),
    );
  }
}

class _NextStopCard extends StatelessWidget {
  final ItineraryActivity activity;
  const _NextStopCard({required this.activity});
  @override
  Widget build(BuildContext context) {
    return RRCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.rr.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.navigation, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Next stop',
                    style: TextStyle(
                        color: context.rr.textSecondary, fontSize: 11)),
                Text(activity.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    TagChip(
                      label: '${formatTime(activity.time)} · ${activity.duration.inMinutes}m',
                      icon: Icons.schedule,
                    ),
                    if (activity.locationName != null)
                      TagChip(
                        label: activity.locationName!,
                        icon: Icons.place_outlined,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
  @override
  Widget build(BuildContext context) {
    final c = color ?? context.rr.primary;
    return RRCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13)),
        ],
      ),
    );
  }
}
