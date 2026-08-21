import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_error_retry.dart';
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

/// Aadhar verification status for the signed-in guide.
final _aadharStatusProvider = FutureProvider<AadharStatus?>((ref) {
  return ref.watch(guidesRepoProvider).aadharStatus();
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
          Text(
            'Your guide profile is live. Travellers can now match with you.',
            style: TextStyle(color: context.rr.textSecondary),
          ),
          const SizedBox(height: 20),
          const _AadharVerificationCard(),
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
              loading: () => const NetworkLoading(compact: true),
              error: (_, _) => NetworkErrorRetry(
                compact: true,
                onRetry: () => ref.invalidate(_receivedRequestsProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return RRCard(
                    child: Row(
                      children: [
                        Icon(Icons.inbox_outlined, color: rr.textMuted),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'No requests yet. Travellers who match your expertise will appear here.',
                            style: TextStyle(color: context.rr.textSecondary),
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
                            try {
                              await ref
                                  .read(guidesRepoProvider)
                                  .acceptRequest(r.id);
                              if (!context.mounted) return;
                              _snack(context, 'Accepted');
                              ref.invalidate(_receivedRequestsProvider);
                            } catch (_) {
                              if (!context.mounted) return;
                              _snack(context,
                                  "Couldn't accept — check your connection.");
                            }
                          },
                          onReject: () async {
                            try {
                              await ref
                                  .read(guidesRepoProvider)
                                  .rejectRequest(r.id);
                              if (!context.mounted) return;
                              _snack(context, 'Rejected');
                              ref.invalidate(_receivedRequestsProvider);
                            } catch (_) {
                              if (!context.mounted) return;
                              _snack(context,
                                  "Couldn't reject — check your connection.");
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
            'Tourists who match your expertise can now message you and request bookings.',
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
          loading: () => const NetworkLoading(compact: true),
          error: (_, _) => NetworkErrorRetry(
            compact: true,
            onRetry: () => ref.invalidate(_availabilityProvider),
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
    try {
      await ref.read(guidesRepoProvider).deleteAvailability(s.id);
      if (!context.mounted) return;
      _snack(context, 'Slot removed.');
      ref.invalidate(_availabilityProvider);
    } catch (_) {
      if (!context.mounted) return;
      _snack(context, "Couldn't remove slot — check your connection.");
    }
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

    try {
      await ref.read(guidesRepoProvider).createAvailability(
            startsAt: startsAt,
            endsAt: endsAt,
          );
      if (!context.mounted) return;
      _snack(context, 'Slot added.');
      ref.invalidate(_availabilityProvider);
      return;
    } catch (_) {
      if (!context.mounted) return;
      _snack(context, "Couldn't add slot — check your connection.");
    }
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
                  backgroundColor: context.rr.primarySoft,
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

/// Guide Aadhar verification card. Shows current status; opens a bottom-sheet
/// form to submit a demo Aadhar number.
class _AadharVerificationCard extends ConsumerWidget {
  const _AadharVerificationCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final async = ref.watch(_aadharStatusProvider);
    final status = async.maybeWhen<AadharStatus?>(
        data: (v) => v, orElse: () => null);
    final verified = status?.isVerified ?? false;

    final headerColor = verified ? scheme.primary : scheme.tertiary;
    final title = verified ? 'Aadhar verified' : 'Verify your Aadhar';
    final subtitle = verified
        ? '${status?.aadharMasked ?? 'ID on file'} · Travellers see a verified badge on your profile.'
        : 'Submit a 12-digit Aadhar number for demo verification. Travellers filter for verified guides.';

    return RRCard(
      color: headerColor,
      border: Border.all(color: headerColor),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(verified ? Icons.verified : Icons.verified_user_outlined,
                  color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
              ),
              TagChip(
                label: 'Demo',
                background: Colors.white.withValues(alpha: 0.2),
                foreground: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => _openSheet(context, ref, verified),
              icon: Icon(verified ? Icons.refresh : Icons.badge_outlined,
                  color: Colors.white, size: 18),
              label: Text(verified ? 'Resubmit' : 'Submit Aadhar',
                  style: const TextStyle(color: Colors.white)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white70),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSheet(BuildContext context, WidgetRef ref, bool verified) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _AadharForm(
          onSubmit: (aadhar) async {
            try {
              await ref.read(guidesRepoProvider).submitAadhar(aadhar);
              if (!context.mounted) return;
              Navigator.of(context).pop();
              _snack(context, 'Aadhar submitted — you\'re verified (demo).');
              ref.invalidate(_aadharStatusProvider);
            } catch (_) {
              if (!context.mounted) return;
              Navigator.of(context).pop();
              _snack(context,
                  "Couldn't reach the server. Check your connection and try again.");
            }
          },
        ),
      ),
    );
  }
}

class _AadharForm extends StatefulWidget {
  final Future<void> Function(String aadhar) onSubmit;
  const _AadharForm({required this.onSubmit});

  @override
  State<_AadharForm> createState() => _AadharFormState();
}

class _AadharFormState extends State<_AadharForm> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final raw = _controller.text.replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp(r'^\d{12}$').hasMatch(raw)) {
      setState(() => _error = 'Aadhar must be exactly 12 digits.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await widget.onSubmit(raw);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Aadhar verification',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Demo check only — validates format, does not call UIDAI.',
              style: TextStyle(color: rr.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              maxLength: 14,
              decoration: InputDecoration(
                labelText: 'Aadhar number',
                hintText: 'XXXX XXXX XXXX',
                errorText: _error,
                prefixIcon: const Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.verified_user_outlined),
                label: Text(_busy ? 'Verifying…' : 'Verify Aadhar'),
              ),
            ),
          ],
        ),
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

