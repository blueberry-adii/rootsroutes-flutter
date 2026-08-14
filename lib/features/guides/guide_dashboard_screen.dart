import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/availability_slot.dart';
import '../../data/models/guide_request.dart';
import '../../data/repositories/guides_repository.dart';

/// Fetches guide-side stats from `GET /guides/me/stats`. Null → we're
/// either offline or the current user isn't a guide record yet.
final _guideStatsProvider = FutureProvider<GuideStats?>((ref) {
  return ref.watch(guidesRepoProvider).myStats();
});

/// Incoming requests, most recent first. Refreshed on pull-to-refresh
/// and after each accept/reject.
final _receivedRequestsProvider =
    FutureProvider<List<GuideRequest>>((ref) {
  return ref.watch(guidesRepoProvider).receivedRequests();
});

final _availabilityProvider =
    FutureProvider<List<AvailabilitySlot>>((ref) {
  return ref.watch(guidesRepoProvider).listAvailability();
});

/// Landing screen for a signed-in Local Guide.
class GuideDashboardScreen extends ConsumerWidget {
  const GuideDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final scheme = Theme.of(context).colorScheme;
    final rr = context.rr;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guide dashboard'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              await ref.read(authServiceProvider).signOut();
              if (context.mounted) context.go(AppRoutes.signIn);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text('Namaskaram, ${user?.name ?? 'Guide'}',
              style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 4),
          const Text(
            'Your guide profile is live. Travellers can now match with you.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          RRCard(
            color: scheme.primary,
            border: Border.all(color: scheme.primary),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Verification pending',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16)),
                      SizedBox(height: 2),
                      Text(
                        'Submit ID + one community reference to become a verified guide.',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                TagChip(
                  label: 'Demo',
                  background: Colors.white.withValues(alpha: 0.2),
                  foreground: Colors.white,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Consumer(builder: (context, ref, _) {
            final async = ref.watch(_guideStatsProvider);
            final stats = async.maybeWhen<GuideStats?>(
                data: (v) => v, orElse: () => null);
            return Row(
              children: [
                _StatBox(
                  label: 'This month',
                  value: formatInr(stats?.earningsThisMonthInr ?? 0),
                  color: scheme.primary,
                ),
                _StatBox(
                  label: 'Requests',
                  value: '${stats?.incomingRequests ?? 0}',
                  color: rr.ocean,
                ),
                _StatBox(
                  label: 'Rating',
                  value: stats == null || stats.totalReviews == 0
                      ? '—'
                      : stats.averageRating.toStringAsFixed(1),
                  color: scheme.secondary,
                ),
              ],
            );
          }),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Incoming requests'),
          Consumer(builder: (context, ref, _) {
            final async = ref.watch(_receivedRequestsProvider);
            return async.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => RRCard(
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: rr.risk),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Couldn\'t load requests. Pull to retry.'),
                    ),
                  ],
                ),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return RRCard(
                    child: Row(
                      children: [
                        Icon(Icons.inbox_outlined, color: rr.textMuted),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'No requests yet. Travellers who match your expertise will appear here.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final r in list.take(10))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RequestTile(
                          request: r,
                          onAccept: () async {
                            final ok = await ref
                                .read(guidesRepoProvider)
                                .acceptRequest(r.id);
                            if (!context.mounted) return;
                            _snack(context,
                                ok ? 'Accepted' : 'Couldn\'t accept.');
                            if (ok) {
                              ref.invalidate(_receivedRequestsProvider);
                            }
                          },
                          onReject: () async {
                            final ok = await ref
                                .read(guidesRepoProvider)
                                .rejectRequest(r.id);
                            if (!context.mounted) return;
                            _snack(context,
                                ok ? 'Rejected' : 'Couldn\'t reject.');
                            if (ok) {
                              ref.invalidate(_receivedRequestsProvider);
                            }
                          },
                        ),
                      ),
                  ],
                );
              },
            );
          }),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Availability'),
          const _AvailabilitySection(),
          const SizedBox(height: 24),
          Text(
            'Messaging + payouts ship after MVP.',
            style: TextStyle(color: rr.textMuted, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _AvailabilitySection extends ConsumerWidget {
  const _AvailabilitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_availabilityProvider);
    final rr = context.rr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => RRCard(
            child: Text('Couldn\'t load availability.',
                style: TextStyle(color: rr.textMuted)),
          ),
          data: (slots) {
            if (slots.isEmpty) {
              return RRCard(
                child: Row(
                  children: [
                    Icon(Icons.event_available_outlined,
                        color: rr.textMuted),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'No availability slots yet. Tourists can\'t book you until you add one.',
                      ),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: [
                for (final s in slots)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SlotTile(
                      slot: s,
                      onDelete: () => _delete(context, ref, s),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _add(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('Add slot'),
        ),
      ],
    );
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, AvailabilitySlot s) async {
    final ok = await ref.read(guidesRepoProvider).deleteAvailability(s.id);
    if (!context.mounted) return;
    _snack(context, ok ? 'Slot removed.' : 'Couldn\'t remove slot.');
    if (ok) ref.invalidate(_availabilityProvider);
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (range == null || !context.mounted) return;
    final startTime =
        await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (startTime == null || !context.mounted) return;
    final endTime =
        await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 18, minute: 0));
    if (endTime == null || !context.mounted) return;

    final startsAt = DateTime(range.start.year, range.start.month,
        range.start.day, startTime.hour, startTime.minute);
    final endsAt = DateTime(range.end.year, range.end.month, range.end.day,
        endTime.hour, endTime.minute);

    final created = await ref.read(guidesRepoProvider).createAvailability(
          startsAt: startsAt,
          endsAt: endsAt,
        );
    if (!context.mounted) return;
    _snack(context, created != null ? 'Slot added.' : 'Couldn\'t add slot.');
    if (created != null) ref.invalidate(_availabilityProvider);
  }
}

class _SlotTile extends StatelessWidget {
  final AvailabilitySlot slot;
  final VoidCallback onDelete;
  const _SlotTile({required this.slot, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return RRCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.event_available_outlined, color: rr.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_fmtDate(slot.startsAt)} → ${_fmtDate(slot.endsAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_fmtTime(slot.startsAt)} – ${_fmtTime(slot.endsAt)}',
                  style: TextStyle(color: rr.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Remove slot',
            icon: Icon(Icons.close, color: rr.textMuted),
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  String _fmtTime(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: rr.divider),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 18)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(color: rr.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

void _snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

class _RequestTile extends StatelessWidget {
  final GuideRequest request;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  const _RequestTile({
    required this.request,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (request.touristAvatar != null &&
                  request.touristAvatar!.isNotEmpty)
                NetworkImageBox(
                  url: request.touristAvatar!,
                  width: 40,
                  height: 40,
                  borderRadius: BorderRadius.circular(999),
                )
              else
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    request.touristName.isEmpty
                        ? '?'
                        : request.touristName.characters.first.toUpperCase(),
                    style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(request.touristName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    if (request.tripDestination != null)
                      Text(
                        '${request.tripOrigin ?? "—"} → ${request.tripDestination}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: rr.textSecondary, fontSize: 12),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      'For ${request.requestedDate.day}/${request.requestedDate.month}',
                      style:
                          TextStyle(color: rr.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(status: request.status),
            ],
          ),
          if (request.message != null && request.message!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: rr.surfaceAlt,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(request.message!,
                  style: const TextStyle(fontSize: 13, height: 1.4)),
            ),
          ],
          if (request.status == GuideRequestStatus.pending) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: onAccept,
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final GuideRequestStatus status;
  const _StatusPill({required this.status});
  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (status) {
      GuideRequestStatus.pending => ('Pending', rr.caution),
      GuideRequestStatus.accepted => ('Accepted', rr.safe),
      GuideRequestStatus.rejected => ('Rejected', rr.risk),
      GuideRequestStatus.cancelled => ('Cancelled', scheme.onSurface),
    };
    return TagChip(
      label: label,
      background: color.withValues(alpha: 0.12),
      foreground: color,
    );
  }
}

