import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/safety_pill.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/itinerary.dart';
import '../../data/models/trip.dart';
import 'add_activity_sheet.dart';

class ItineraryScreen extends ConsumerStatefulWidget {
  final Trip trip;
  const ItineraryScreen({super.key, required this.trip});
  @override
  ConsumerState<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends ConsumerState<ItineraryScreen>
    with TickerProviderStateMixin {
  late TabController _controller;
  late Trip _trip;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _trip = widget.trip;
    _controller =
        TabController(length: _trip.itinerary.days.length, vsync: this);
    // Pull the freshest itinerary from the server so edits made on other
    // devices show up. Silently no-op offline.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshFromServer());
  }

  Future<void> _refreshFromServer() async {
    final api = ref.read(tripsApiRepoProvider);
    if (!api.live || _trip.id.isEmpty) return;
    setState(() => _syncing = true);
    try {
      final freshItinerary = await api.fetchItinerary(_trip);
      if (freshItinerary == null || !mounted) return;
      final newTrip = _trip.copyWith(itinerary: freshItinerary);
      setState(() {
        _trip = newTrip;
        // Rebuild the tab controller if day count changed.
        if (_controller.length != freshItinerary.days.length) {
          _controller.dispose();
          _controller = TabController(
              length: freshItinerary.days.length, vsync: this);
        }
      });
      // Push through to session-wide providers so other screens see it too.
      ref.read(tripsProvider.notifier).state = ref
          .read(tripsProvider)
          .map((t) => t.id == newTrip.id ? newTrip : t)
          .toList();
      if (ref.read(activeTripProvider)?.id == newTrip.id) {
        ref.read(activeTripProvider.notifier).state = newTrip;
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  void _toggleVisited(int dayIdx, ItineraryActivity a) {
    final nowVisited = !a.visited;
    final snapshot = _trip;
    _replaceActivity(dayIdx, a.id,
        (existing) => existing.copyWith(visited: nowVisited));
    // Best-effort backend sync. Roll back on failure so the UI stays honest.
    ref
        .read(tripsApiRepoProvider)
        .updateItemStatus(itemId: a.id, visited: nowVisited)
        .catchError((_) => _rollback(snapshot,
            'Couldn\'t sync activity status.'));
  }

  Future<void> _removeActivity(int dayIdx, ItineraryActivity a) async {
    final snapshot = _trip;
    final days = [..._trip.itinerary.days];
    final acts = [...days[dayIdx].activities]
      ..removeWhere((x) => x.id == a.id);
    days[dayIdx] = days[dayIdx].copyWith(activities: acts);
    _commit(days);

    // Only sync if we have a server id (persisted trip in live mode).
    final api = ref.read(tripsApiRepoProvider);
    if (!api.live) return;
    final ok = await api.deleteItem(a.id);
    if (!ok && mounted) {
      _rollback(snapshot, 'Couldn\'t delete "${a.title}". Restored.');
    }
  }

  Future<void> _addActivity(int dayIdx) async {
    final day = _trip.itinerary.days[dayIdx];
    final added = await AddActivitySheet.show(context, day.date);
    if (added == null) return;
    final snapshot = _trip;

    // Optimistic insert.
    final days = [..._trip.itinerary.days];
    final acts = [...days[dayIdx].activities, added]
      ..sort((a, b) => a.time.compareTo(b.time));
    days[dayIdx] = day.copyWith(activities: acts);
    _commit(days);

    final api = ref.read(tripsApiRepoProvider);
    final tripDayId = day.serverId;
    // Skip sync if offline OR if the day was never persisted (mock-only trip).
    if (!api.live || tripDayId == null) return;

    final serverId = await api.addItem(
      tripId: _trip.id,
      tripDayId: tripDayId,
      activity: added,
      orderIndex: acts.indexWhere((x) => x.id == added.id),
    );
    if (serverId == null) {
      if (mounted) _rollback(snapshot, 'Couldn\'t save the new activity.');
      return;
    }
    // Replace the temp id with the server-issued one.
    _replaceActivity(dayIdx, added.id,
        (existing) => existing.copyWithId(serverId));
  }

  void _commit(List<ItineraryDay> days) {
    final newTrip = _trip.copyWith(itinerary: _trip.itinerary.copyWith(days: days));
    setState(() => _trip = newTrip);
    ref.read(tripsProvider.notifier).state = ref
        .read(tripsProvider)
        .map((t) => t.id == newTrip.id ? newTrip : t)
        .toList();
    if (ref.read(activeTripProvider)?.id == newTrip.id) {
      ref.read(activeTripProvider.notifier).state = newTrip;
    }
  }

  void _replaceActivity(
    int dayIdx,
    String id,
    ItineraryActivity Function(ItineraryActivity) update,
  ) {
    final days = [..._trip.itinerary.days];
    final day = days[dayIdx];
    final acts = [...day.activities];
    final ai = acts.indexWhere((x) => x.id == id);
    if (ai < 0) return;
    acts[ai] = update(acts[ai]);
    days[dayIdx] = day.copyWith(activities: acts);
    _commit(days);
  }

  void _rollback(Trip snapshot, String message) {
    setState(() => _trip = snapshot);
    ref.read(tripsProvider.notifier).state = ref
        .read(tripsProvider)
        .map((t) => t.id == snapshot.id ? snapshot : t)
        .toList();
    if (ref.read(activeTripProvider)?.id == snapshot.id) {
      ref.read(activeTripProvider.notifier).state = snapshot;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final days = _trip.itinerary.days;
    return DefaultTabController(
      length: days.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Itinerary'),
          bottom: TabBar(
            controller: _controller,
            isScrollable: true,
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              for (int i = 0; i < days.length; i++)
                Tab(text: 'Day ${i + 1}'),
            ],
          ),
          actions: [
            if (_syncing)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else
              IconButton(
                tooltip: 'Refresh from server',
                onPressed: _refreshFromServer,
                icon: const Icon(Icons.refresh),
              ),
            IconButton(
              tooltip: 'Start trip',
              onPressed: () {
                ref.read(activeTripProvider.notifier).state =
                    _trip.copyWith(status: TripStatus.active);
                context.push(AppRoutes.tracking,
                    extra: _trip.copyWith(status: TripStatus.active));
              },
              icon: const Icon(Icons.play_arrow_rounded),
            ),
          ],
        ),
        body: TabBarView(
          controller: _controller,
          children: [
            for (int i = 0; i < days.length; i++)
              _DayView(
                dayIdx: i,
                day: days[i],
                onToggle: (a) => _toggleVisited(i, a),
                onRemove: (a) => _removeActivity(i, a),
                onAdd: () => _addActivity(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  final int dayIdx;
  final ItineraryDay day;
  final ValueChanged<ItineraryActivity> onToggle;
  final ValueChanged<ItineraryActivity> onRemove;
  final VoidCallback onAdd;
  const _DayView({
    required this.dayIdx,
    required this.day,
    required this.onToggle,
    required this.onRemove,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        SectionHeader(
          title: formatDayLabel(dayIdx, day.date),
          subtitle: '${day.activities.length} activities · ${formatInr(day.dayCost)}',
        ),
        for (int i = 0; i < day.activities.length; i++)
          _ActivityCard(
            index: i,
            isLast: i == day.activities.length - 1,
            activity: day.activities[i],
            onToggle: () => onToggle(day.activities[i]),
            onRemove: () => onRemove(day.activities[i]),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: const Text('Add activity'),
        ),
      ],
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final int index;
  final bool isLast;
  final ItineraryActivity activity;
  final VoidCallback onToggle;
  final VoidCallback onRemove;
  const _ActivityCard({
    required this.index,
    required this.isLast,
    required this.activity,
    required this.onToggle,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final a = activity;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 60,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Text(formatTime(a.time),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 4),
                Text('${a.duration.inMinutes}m',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 11)),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : AppColors.divider,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12, right: 8),
            child: Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: a.visited ? AppColors.primary : AppColors.surface,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: a.visited
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: RRCard(
                onTap: onToggle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _kindIcon(a.kind),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(a.title,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: a.visited
                                      ? AppColors.textMuted
                                      : AppColors.textPrimary,
                                  decoration: a.visited
                                      ? TextDecoration.lineThrough
                                      : null)),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'remove') onRemove();
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                                value: 'remove', child: Text('Remove')),
                          ],
                          icon: const Icon(Icons.more_horiz,
                              color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    if (a.subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 26, top: 2),
                        child: Text(a.subtitle,
                            style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12)),
                      ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(left: 26),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (a.locationName != null)
                            TagChip(
                              label: a.locationName!,
                              icon: Icons.place_outlined,
                            ),
                          TagChip(
                            label: formatInr(a.approxCostInr),
                            icon: Icons.currency_rupee,
                          ),
                          SafetyPill(level: a.safety),
                        ],
                      ),
                    ),
                    if (a.localTip != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(left: 26),
                        decoration: BoxDecoration(
                          color: AppColors.rootsSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.tips_and_updates_outlined,
                                size: 16, color: AppColors.roots),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Local tip · ${a.localTip}',
                                style: const TextStyle(
                                    color: AppColors.roots,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kindIcon(ActivityKind k) {
    final (icon, color) = switch (k) {
      ActivityKind.travel => (Icons.directions_transit, AppColors.ocean),
      ActivityKind.checkIn => (Icons.hotel_outlined, AppColors.primary),
      ActivityKind.sightsee => (Icons.location_city, AppColors.accent),
      ActivityKind.meal => (Icons.restaurant, AppColors.accent),
      ActivityKind.experience => (Icons.local_activity, AppColors.roots),
      ActivityKind.rest => (Icons.bedtime_outlined, AppColors.textMuted),
    };
    return Icon(icon, size: 18, color: color);
  }
}
