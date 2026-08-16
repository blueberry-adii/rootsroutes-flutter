import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/launchers.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/safety.dart';
import '../../data/models/trip.dart';

/// Fetches safety zones + emergency points from the backend (with mock
/// fallback via [SafetyRepository]). Auto-refreshes when the API mode
/// flips between live and offline.
final _safetyZonesProvider = FutureProvider<List<SafetyZone>>((ref) {
  return ref.watch(safetyRepoProvider).zones();
});

final _emergencyPointsProvider = FutureProvider<List<EmergencyPoint>>((ref) {
  return ref.watch(safetyRepoProvider).emergencyPoints();
});

class SafetyCenterScreen extends ConsumerWidget {
  const SafetyCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(activeTripProvider);
    final zones = ref.watch(_safetyZonesProvider);
    final points = ref.watch(_emergencyPointsProvider);
    final rr = context.rr;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(_safetyZonesProvider);
          ref.invalidate(_emergencyPointsProvider);
          await ref.read(_safetyZonesProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Text('Safety center',
                style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 4),
            Text(
              'Safety-aware — never guarantees. We show risk indicators, not "100% safe".',
              style: TextStyle(color: rr.textSecondary),
            ),
            const SizedBox(height: 20),
            _StatusCard(
              hasTrip: trip != null,
              destination:
                  trip?.request.destination ?? 'No active trip',
              guide: trip?.itinerary.recommendedGuide?.guide.name,
            ),
            const SizedBox(height: 20),
            _ActionsGrid(trip: trip),
            const SizedBox(height: 24),
            const SectionHeader(
              title: 'Safety zones near you',
              subtitle: 'Live from backend.',
            ),
            zones.when(
              loading: () => const NetworkLoading(compact: true),
              error: (_, _) => NetworkErrorRetry(
                compact: true,
                onRetry: () => ref.invalidate(_safetyZonesProvider),
              ),
              data: (list) => Column(
                children: list
                    .map((z) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ZoneTile(zone: z),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Emergency contacts'),
            points.when(
              loading: () => const NetworkLoading(compact: true),
              error: (_, _) => NetworkErrorRetry(
                compact: true,
                onRetry: () => ref.invalidate(_emergencyPointsProvider),
              ),
              data: (list) => Column(
                children: list
                    .map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _EmergencyTile(point: p),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: rr.oceanSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: rr.ocean),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Prototype only — do not rely on this app for actual emergencies. Always call 112.',
                      style: TextStyle(color: rr.ocean, fontSize: 12),
                    ),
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

class _ActionsGrid extends ConsumerWidget {
  final Trip? trip;
  const _ActionsGrid({required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rr = context.rr;
    Future<void> shareTripLocation() async {
      final destination = trip?.request.destination ?? 'my trip';
      final tripId = trip?.id;

      // If the user has trusted contacts on file + we're online + this is a
      // real trip, hit the backend endpoint so the server SMSes them the
      // tracking link. Otherwise fall back to clipboard copy.
      if (tripId != null) {
        final contacts = await ref
            .read(safetyApiRepoProvider)
            .listTrustedContacts();
        if (contacts.isNotEmpty) {
          final ok = await ref.read(tripsApiRepoProvider).shareTrip(
                tripId: tripId,
                contactIds: contacts.map((c) => c.id).toList(),
              );
          ref.read(notificationsProvider.notifier).push(
                category: AppNotificationCategory.safety,
                title: ok
                    ? 'Trip shared with ${contacts.length} contact${contacts.length == 1 ? '' : 's'}'
                    : 'Trip share pending',
                body: ok
                    ? contacts.map((c) => c.contact.name).join(', ')
                    : 'Backend offline — we\'ll retry when reconnected.',
              );
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(ok
                    ? 'Shared with ${contacts.length} contact${contacts.length == 1 ? '' : 's'}.'
                    : 'Backend offline. Try again later.')),
          );
          return;
        }
      }

      // Fallback: copy a summary to the clipboard.
      final text =
          'I\'m travelling to $destination via Roots & Routes. '
          'Add me a trusted contact in Settings so I can share live next time.';
      await Launchers.copy(text);
      ref.read(notificationsProvider.notifier).push(
            category: AppNotificationCategory.safety,
            title: 'Trip summary copied',
            body: 'Paste it to your contact. Add trusted contacts in Settings for live sharing.',
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Trip summary copied to clipboard.')),
      );
    }

    Future<void> reportIssue() async {
      final reason = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const _ReportSheet(),
      );
      if (reason == null) return;
      ref.read(notificationsProvider.notifier).push(
            category: AppNotificationCategory.safety,
            title: 'Report submitted',
            body: reason,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks — report saved locally.')),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.share_location,
                label: 'Share trip',
                onTap: shareTripLocation,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionCard(
                icon: Icons.emergency,
                label: 'Emergency',
                color: rr.risk,
                onTap: () => context.push(AppRoutes.emergency),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.local_hospital_outlined,
                label: 'Find assistance',
                onTap: () => context.push(AppRoutes.emergency),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionCard(
                icon: Icons.report_outlined,
                label: 'Report an issue',
                onTap: reportIssue,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet();
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _controller = TextEditingController();
  String _category = 'Safety concern';

  static const _categories = [
    'Safety concern',
    'Unverified guide',
    'Wrong information',
    'Inappropriate content',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Report an issue',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 6),
              Text('Your report goes to a local moderator queue.',
                  style: TextStyle(color: rr.textSecondary)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories
                    .map((c) => ChoiceChip(
                          label: Text(c),
                          selected: _category == c,
                          onSelected: (_) => setState(() => _category = c),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'What happened? (optional)',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        final text = _controller.text.trim();
                        Navigator.of(context).pop(
                          text.isEmpty ? _category : '$_category · $text',
                        );
                      },
                      child: const Text('Submit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final bool hasTrip;
  final String destination;
  final String? guide;
  const _StatusCard(
      {required this.hasTrip, required this.destination, this.guide});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      color: scheme.primary,
      border: Border.all(color: scheme.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_outlined, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    hasTrip
                        ? 'Current trip · $destination'
                        : 'No active trip',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              const _StatusChip(text: 'Safety-aware route · Active'),
              if (guide != null)
                _StatusChip(text: 'Guide · $guide (verified)'),
              const _StatusChip(text: 'Trip sharing · On'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  const _StatusChip({required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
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

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return RRCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: c),
          ),
          const SizedBox(height: 10),
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 14)),
        ],
      ),
    );
  }
}

class _ZoneTile extends StatelessWidget {
  final SafetyZone zone;
  const _ZoneTile({required this.zone});
  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    Color c;
    IconData i;
    switch (zone.level) {
      case SafetyZoneLevel.info:
        c = rr.ocean;
        i = Icons.info_outline;
        break;
      case SafetyZoneLevel.caution:
        c = rr.caution;
        i = Icons.warning_amber_outlined;
        break;
      case SafetyZoneLevel.avoid:
        c = rr.risk;
        i = Icons.block_flipped;
        break;
    }
    return RRCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(i, color: c),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(zone.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                    const SizedBox(width: 8),
                    TagChip(
                      label: zone.level.name.toUpperCase(),
                      background: c.withValues(alpha: 0.12),
                      foreground: c,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(zone.reason,
                    style: TextStyle(
                        color: rr.textSecondary, fontSize: 12)),
                const SizedBox(height: 4),
                Text('Radius · ${zone.radiusMeters.toStringAsFixed(0)}m',
                    style: TextStyle(
                        color: rr.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyTile extends ConsumerWidget {
  final EmergencyPoint point;
  const _EmergencyTile({required this.point});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rr = context.rr;
    IconData icon;
    switch (point.category) {
      case 'hospital':
        icon = Icons.local_hospital_outlined;
        break;
      case 'police':
        icon = Icons.local_police_outlined;
        break;
      case 'fire':
        icon = Icons.local_fire_department_outlined;
        break;
      default:
        icon = Icons.support_agent_outlined;
    }
    Future<void> call() async {
      final ok = await Launchers.dial(point.phone);
      if (!ok) {
        await Launchers.copy(point.phone);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${point.phone} copied to clipboard.')),
        );
      }
    }

    return RRCard(
      onTap: call,
      child: Row(
        children: [
          Icon(icon, color: rr.risk),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(point.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                Text(point.phone,
                    style: TextStyle(
                        color: rr.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            onPressed: call,
            tooltip: 'Call ${point.name}',
            icon: Icon(Icons.call, color: rr.risk),
            style: IconButton.styleFrom(
              backgroundColor: rr.risk.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

