import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/location_service.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/launchers.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/routing/app_router.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/safety.dart';
import '../../data/repositories/safety_api_repository.dart';
import 'package:go_router/go_router.dart';

/// India national emergency number. Wired to the big SOS button.
const String _nationalEmergency = '112';

class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key});
  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends ConsumerState<EmergencyScreen> {
  bool _triggered = false;
  bool _loadingPoints = true;
  List<EmergencyPoint> _points = const [];
  List<TrustedContactRecord> _contacts = const [];

  @override
  void initState() {
    super.initState();
    _loadPoints();
    _loadContacts();
  }

  Future<void> _loadPoints() async {
    try {
      final points =
          await ref.read(safetyRepoProvider).emergencyPoints();
      if (!mounted) return;
      setState(() {
        _points = points;
        _loadingPoints = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingPoints = false);
    }
  }

  Future<void> _loadContacts() async {
    final list =
        await ref.read(safetyApiRepoProvider).listTrustedContacts();
    if (!mounted) return;
    setState(() => _contacts = list);
  }

  Future<void> _triggerSos() async {
    setState(() => _triggered = true);
    final trip = ref.read(activeTripProvider);

    // Step 1: try to get real GPS coordinates. Never fake them — if the user
    // denies permission or GPS is off, we send the SOS without coordinates.
    final loc = await ref.read(locationServiceProvider).getCurrentLocation();

    if (loc.error != null && mounted) {
      // Surface the reason so the user knows exactly what happened.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.error!.userMessage)),
      );
    }

    // Step 2: POST the SOS. Backend accepts optional coordinates.
    final alertId = await ref.read(safetyApiRepoProvider).postSos(
          latitude: loc.latitude ?? 0,
          longitude: loc.longitude ?? 0,
          tripId: trip?.id,
        );

    // Step 3: log to the local notification feed.
    ref.read(notificationsProvider.notifier).push(
          category: AppNotificationCategory.safety,
          title: 'SOS triggered',
          body: [
            if (loc.hasCoordinates)
              'Location: ${loc.latitude!.toStringAsFixed(4)}, ${loc.longitude!.toStringAsFixed(4)}.'
            else
              'Location: not available (permission or GPS off).',
            if (alertId != null)
              'Trusted contacts notified. Alert #$alertId.'
            else
              'Backend offline — no contacts notified.',
            'Dialer opening for $_nationalEmergency.',
          ].join(' '),
        );

    // Step 4: open the dialer.
    final ok = await Launchers.dial(_nationalEmergency);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'This device can\'t dial. Long-press the phone number to copy.')),
      );
    }
  }

  Future<void> _call(String phone, String label) async {
    final ok = await Launchers.dial(phone);
    if (!mounted) return;
    if (!ok) {
      await Launchers.copy(phone);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label copied to clipboard.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = ref.watch(activeTripProvider);
    final guide = trip?.itinerary.recommendedGuide?.guide;
    final rr = context.rr;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency'),
        backgroundColor: rr.risk,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          GestureDetector(
            onTap: _triggerSos,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 220,
              decoration: BoxDecoration(
                color: rr.risk,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: rr.risk.withValues(alpha: 0.4),
                    blurRadius: _triggered ? 40 : 20,
                    spreadRadius: _triggered ? 4 : 2,
                  ),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_triggered ? Icons.check_circle : Icons.emergency,
                        color: Colors.white, size: 60),
                    const SizedBox(height: 10),
                    Text(_triggered ? 'DIALER OPENED' : 'I NEED HELP',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text('Tap to call 112 · India emergency',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Your context'),
          RRCard(
            child: Column(
              children: [
                _row(
                  Icons.person_outline,
                  'Trusted contacts',
                  _contacts.isEmpty
                      ? 'None on file — tap to add'
                      : _contacts
                          .take(2)
                          .map((c) => '${c.contact.name} · ${c.contact.phone}')
                          .join('\n'),
                  onTap: () => context.push(AppRoutes.trustedContacts),
                ),
                const Divider(height: 20),
                _row(Icons.handshake_outlined, 'Assigned guide',
                    guide?.name ?? 'Not assigned'),
                const Divider(height: 20),
                _row(
                  Icons.local_hospital_outlined,
                  'Nearest help',
                  _points.isEmpty
                      ? 'Loading…'
                      : '${_points.first.name} · ${_points.first.phone}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Quick call'),
          if (_loadingPoints)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            ..._points.take(6).map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: RRCard(
                      onTap: () => _call(p.phone, p.name),
                      child: Row(
                        children: [
                          Icon(_iconFor(p.category), color: rr.risk),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text(p.phone,
                                    style: TextStyle(
                                        color: rr.textSecondary,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: rr.risk,
                              minimumSize: const Size(96, 40),
                            ),
                            onPressed: () => _call(p.phone, p.name),
                            icon: const Icon(Icons.call, size: 16),
                            label: const Text('Call'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: rr.risk.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_outlined, size: 18, color: rr.risk),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Prototype — no automatic emergency dispatch is wired. Always call 112 in a real emergency.',
                    style: TextStyle(color: rr.risk, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value, {VoidCallback? onTap}) {
    final rr = context.rr;
    final child = Row(
      children: [
        Icon(icon, size: 18, color: rr.textSecondary),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: rr.textSecondary)),
        const SizedBox(width: 8),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 6),
          Icon(Icons.chevron_right, color: rr.textMuted, size: 18),
        ],
      ],
    );
    if (onTap == null) return child;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: child,
      ),
    );
  }

  IconData _iconFor(String category) {
    switch (category.toLowerCase()) {
      case 'hospital':
        return Icons.local_hospital_outlined;
      case 'police':
        return Icons.local_police_outlined;
      case 'fire':
        return Icons.local_fire_department_outlined;
      default:
        return Icons.support_agent_outlined;
    }
  }
}
