import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/event_logger.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/services/safety_checkin_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/api_mode_banner.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/rr_card.dart';
import '../notifications/notifications_sheet.dart';
import '../../core/widgets/safety_pill.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/accommodation.dart';
import '../../data/models/destination.dart';
import '../../data/models/experience.dart';
import '../../data/models/guide.dart';
import '../../data/models/itinerary.dart';

/// Persistent bottom-navigation shell driven by StatefulShellRoute so each
/// tab keeps its Navigator, scroll position and widget state.
///
/// Also owns the hourly [SafetyCheckInScheduler] lifetime — starts it on
/// mount, stops on dispose, so a signed-in user gets a safety notification
/// every hour they're using the app.
class MainShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  const MainShell({super.key, required this.navigationShell});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(safetyCheckInSchedulerProvider).start();
    });
  }

  @override
  void dispose() {
    ref.read(safetyCheckInSchedulerProvider).stop();
    // Best-effort flush of buffered events before the shell tears down.
    unawaited(ref.read(eventLoggerProvider).flush());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(ref.read(eventLoggerProvider).flush());
    }
  }

  void _goBranch(int index) {
    widget.navigationShell.goBranch(
      index,
      // Tapping the current tab jumps back to its root.
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: _goBranch,
        animationDuration: const Duration(milliseconds: 300),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Trips',
          ),
          NavigationDestination(
            icon: Icon(Icons.handshake_outlined),
            selectedIcon: Icon(Icons.handshake),
            label: 'Guides',
          ),
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield),
            label: 'Safety',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'You',
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// HOME TAB
// =====================================================================

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final greeting = _greeting();
    final trips = ref.watch(tripsProvider);
    final activeTrip = ref.watch(activeTripProvider);
    final firstName = _firstName(user?.name ?? 'Traveler');

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _TopBar(name: firstName),
          const SizedBox(height: 18),
          Text('$greeting, $firstName',
              style: TextStyle(color: context.rr.textSecondary, fontSize: 15)),
          const SizedBox(height: 2),
          Text('Where do you want to go?',
              style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 18),
          const _PlannerCard(),
          const SizedBox(height: 24),
          if (activeTrip != null) ...[
            const SectionHeader(title: 'Your active journey'),
            _ActiveTripCard(
                onTap: () =>
                    context.push(AppRoutes.tracking, extra: activeTrip)),
            const SizedBox(height: 24),
          ],
          const SectionHeader(
            title: 'Explore',
            subtitle: 'Kerala coast · handpicked',
          ),
          SizedBox(
            height: 255,
            child: _DestinationsStrip(),
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Your trips',
            onSeeAll:
                trips.isEmpty ? null : () => context.go(AppRoutes.trips),
          ),
          if (trips.isEmpty)
            const _NoTripsCard()
          else
            ...trips.take(2).map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TripSummaryTile(
                      title:
                          '${t.request.origin} → ${t.request.destination}',
                      subtitle:
                          '${t.itinerary.durationDays} days · ${formatInr(t.itinerary.estimatedBudgetInr)}',
                      status: t.status.name,
                      onTap: () =>
                          context.push(AppRoutes.itinerary, extra: t),
                    ),
                  ),
                ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Explore like a local',
            subtitle: 'Roots · people, food, culture',
            onSeeAll: () => context.push(AppRoutes.experiences),
          ),
          const _LocalGrid(),
          const SizedBox(height: 24),
          _SafetyCard(onTap: () => context.go(AppRoutes.safetyTab)),
        ],
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _firstName(String full) {
    final trimmed = full.trim();
    if (trimmed.isEmpty) return 'Traveler';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

class _TopBar extends ConsumerWidget {
  final String name;
  const _TopBar({required this.name});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final rr = context.rr;
    final unread = ref.watch(unreadNotificationsProvider);
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: context.rr.primarySoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              name.isNotEmpty ? name.characters.first.toUpperCase() : 'R',
              style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Hi, $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ),
        const ApiModeBanner(),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Traveller stories',
          onPressed: () => context.push(AppRoutes.blogs),
          icon: const Icon(Icons.auto_stories_outlined),
          style: IconButton.styleFrom(
            backgroundColor: scheme.surface,
            shape: CircleBorder(side: BorderSide(color: rr.divider)),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Messages',
          onPressed: () => context.push(AppRoutes.messages),
          icon: const Icon(Icons.chat_bubble_outline),
          style: IconButton.styleFrom(
            backgroundColor: scheme.surface,
            shape: CircleBorder(side: BorderSide(color: rr.divider)),
          ),
        ),
        const SizedBox(width: 8),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => NotificationsSheet.show(context),
              icon: const Icon(Icons.notifications_outlined),
              style: IconButton.styleFrom(
                backgroundColor: scheme.surface,
                shape: CircleBorder(side: BorderSide(color: rr.divider)),
              ),
            ),
            if (unread > 0)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5, vertical: 1),
                  constraints:
                      const BoxConstraints(minWidth: 16, minHeight: 16),
                  decoration: BoxDecoration(
                    color: rr.risk,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: scheme.surface, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PlannerCard extends StatelessWidget {
  const _PlannerCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: context.rr.heroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PLAN A TRIP',
            style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                fontSize: 11),
          ),
          const SizedBox(height: 12),
          const _PlannerRow(
              icon: Icons.trip_origin, label: 'From', value: 'Bangalore'),
          const Divider(color: Colors.white24, height: 20),
          const _PlannerRow(
              icon: Icons.place_outlined, label: 'To', value: 'Varkala'),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: 'Plan my journey',
              icon: Icons.auto_awesome,
              onPressed: () => context.push(AppRoutes.planner),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannerRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _PlannerRow(
      {required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }
}

final _homeDestinationsProvider = FutureProvider<List<Destination>>((ref) {
  return ref.watch(destinationsRepoProvider).list();
});

final _homeGuidesProvider = FutureProvider<List<LocalGuide>>((ref) {
  return ref.watch(guidesRepoProvider).list();
});

final _homeExperiencesProvider = FutureProvider<List<LocalExperience>>((ref) {
  return ref.watch(experiencesRepoProvider).list();
});

final _homeStaysProvider = FutureProvider<List<Accommodation>>((ref) {
  return ref.watch(staysRepoProvider).list();
});

class _DestinationsStrip extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_homeDestinationsProvider);
    return async.when(
      loading: () => const NetworkLoading(compact: true),
      error: (_, _) => NetworkErrorRetry(
        compact: true,
        onRetry: () => ref.invalidate(_homeDestinationsProvider),
      ),
      data: (list) {
        if (list.isEmpty) return const _NoTripsCard();
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) => _DestinationCard(dest: list[i]),
        );
      },
    );
  }
}

class _DestinationCard extends StatelessWidget {
  final Destination dest;
  const _DestinationCard({required this.dest});
  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return SizedBox(
      width: 220,
      child: RRCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push(AppRoutes.destination, extra: dest),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NetworkImageBox(
              url: dest.imageUrl,
              height: 125,
              width: double.infinity,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dest.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(dest.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: rr.textSecondary, fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.star,
                          size: 14, color: Theme.of(context).colorScheme.secondary),
                      const SizedBox(width: 3),
                      Text(dest.rating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: TagChip(
                          label: 'Roots ${dest.rootsScore}',
                          background: rr.rootsSoft,
                          foreground: rr.roots,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoTripsCard extends StatelessWidget {
  const _NoTripsCard();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      onTap: () => context.push(AppRoutes.planner),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.rr.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.auto_awesome, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('No trips yet',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('Plan your first Varkala journey in under a minute.',
                    style: TextStyle(
                        color: context.rr.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: context.rr.textMuted),
        ],
      ),
    );
  }
}

class _TripSummaryTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String status;
  final VoidCallback onTap;
  const _TripSummaryTile({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.route, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: context.rr.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TagChip(
            label: status,
            background: context.rr.primarySoft,
            foreground: scheme.primary,
          ),
        ],
      ),
    );
  }
}

class _ActiveTripCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ActiveTripCard({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      color: scheme.primary,
      border: Border.all(color: scheme.primary),
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: const Row(
        children: [
          Icon(Icons.gps_fixed, color: Colors.white),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your active journey',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
                SizedBox(height: 2),
                Text('Tap to open trip tracker',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: Colors.white),
        ],
      ),
    );
  }
}

/// Home "Explore like a local" tile. Pulls one guide, one experience and one
/// stay from the backend. Loading spinner while fetching, retry card on
/// network failure.
class _LocalGrid extends ConsumerWidget {
  const _LocalGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guidesAsync = ref.watch(_homeGuidesProvider);
    final experiencesAsync = ref.watch(_homeExperiencesProvider);
    final staysAsync = ref.watch(_homeStaysProvider);

    // If any one is still loading, show the compact loader — cheaper than
    // three separate spinners.
    if (guidesAsync.isLoading ||
        experiencesAsync.isLoading ||
        staysAsync.isLoading) {
      return const NetworkLoading(compact: true);
    }
    if (guidesAsync.hasError ||
        experiencesAsync.hasError ||
        staysAsync.hasError) {
      return NetworkErrorRetry(
        compact: true,
        onRetry: () {
          ref.invalidate(_homeGuidesProvider);
          ref.invalidate(_homeExperiencesProvider);
          ref.invalidate(_homeStaysProvider);
        },
      );
    }

    final guides = guidesAsync.value ?? const [];
    final experiences = experiencesAsync.value ?? const [];
    final stays = staysAsync.value ?? const [];

    if (guides.isEmpty && experiences.isEmpty && stays.isEmpty) {
      return const SizedBox.shrink();
    }

    final guide = guides.isNotEmpty ? guides.first : null;
    final experience =
        experiences.length > 2 ? experiences[2] : experiences.isNotEmpty ? experiences.first : null;
    final stay = stays.isNotEmpty ? stays.first : null;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (guide != null)
              Expanded(
                child: _MiniCard(
                  title: guide.name,
                  subtitle:
                      'Local guide · ${guide.expertise.take(2).join(' · ')}',
                  imageUrl: guide.photoUrl,
                  badge: 'Guide',
                  onTap: () =>
                      context.push(AppRoutes.guideDetail, extra: guide),
                ),
              ),
            if (guide != null && experience != null)
              const SizedBox(width: 12),
            if (experience != null)
              Expanded(
                child: _MiniCard(
                  title: experience.name,
                  subtitle: experience.category,
                  imageUrl: experience.imageUrl,
                  badge: 'Experience',
                  onTap: () => context.push(AppRoutes.experiences),
                ),
              ),
          ],
        ),
        if (stay != null) ...[
          const SizedBox(height: 12),
          _MiniCard(
            title: stay.name,
            subtitle:
                '${stay.location} · ${formatInr(stay.pricePerNightInr)}/night',
            imageUrl: stay.imageUrl,
            badge: stay.isCommunity ? 'Community stay' : 'Stay',
            onTap: () => context.push(AppRoutes.stays),
            isWide: true,
          ),
        ],
      ],
    );
  }
}

class _MiniCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imageUrl;
  final String badge;
  final VoidCallback onTap;
  final bool isWide;
  const _MiniCard({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.badge,
    required this.onTap,
    this.isWide = false,
  });
  @override
  Widget build(BuildContext context) {
    return RRCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              NetworkImageBox(
                url: imageUrl,
                height: isWide ? 140 : 110,
                width: double.infinity,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: TagChip(
                  label: badge,
                  // Pill bg fixed white — use the light-mode brand green
                  // so the label has contrast on both themes.
                  background: Colors.white.withValues(alpha: 0.92),
                  foreground: AppColors.primary,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

class _SafetyCard extends StatelessWidget {
  final VoidCallback onTap;
  const _SafetyCard({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return RRCard(
      onTap: onTap,
      color: AppColors.primaryDark,
      border: Border.all(color: AppColors.primaryDark),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.shield_outlined, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text('Your trip is protected',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _SafetyChip(text: 'Verified guides'),
              _SafetyChip(text: 'Safety-aware routes'),
              _SafetyChip(text: 'Emergency assistance'),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: const SafetyPill(level: SafetyIndicator.high),
          ),
        ],
      ),
    );
  }
}

class _SafetyChip extends StatelessWidget {
  final String text;
  const _SafetyChip({required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600)),
    );
  }
}

// =====================================================================
// TRIPS TAB
// =====================================================================

class TripsTab extends ConsumerWidget {
  const TripsTab({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    final trips = await ref.read(tripsApiRepoProvider).listTrips();
    ref.read(tripsProvider.notifier).state = trips;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(tripsProvider);
    final active = ref.watch(activeTripProvider);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text('Your trips',
                style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 4),
            Text('Pull to refresh · trips sync across your devices.',
                style: TextStyle(color: context.rr.textSecondary)),
            const SizedBox(height: 20),
            if (active != null) ...[
              const SectionHeader(title: 'Active'),
              _ActiveTripCard(
                  onTap: () =>
                      context.push(AppRoutes.tracking, extra: active)),
              const SizedBox(height: 20),
            ],
            const SectionHeader(title: 'All trips'),
            if (trips.isEmpty)
              const _NoTripsCard()
            else
              ...trips.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TripSummaryTile(
                    title:
                        '${t.request.origin} → ${t.request.destination}',
                    subtitle:
                        '${t.itinerary.durationDays} days · ${formatInr(t.itinerary.estimatedBudgetInr)}',
                    status: t.status.name,
                    onTap: () =>
                        context.push(AppRoutes.itinerary, extra: t),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Plan a new trip',
              icon: Icons.add,
              onPressed: () => context.push(AppRoutes.planner),
            ),
          ],
        ),
      ),
    );
  }
}
