import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/event_logger.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/itinerary.dart';
import '../../data/models/trip.dart';

const _steps = [
  'Understanding your preferences…',
  'Finding suitable routes…',
  'Discovering local experiences…',
  'Matching local guides…',
  'Checking safety indicators…',
  'Optimizing your itinerary…',
];

class TripGeneratingScreen extends ConsumerStatefulWidget {
  final TripRequest request;
  const TripGeneratingScreen({super.key, required this.request});

  @override
  ConsumerState<TripGeneratingScreen> createState() =>
      _TripGeneratingScreenState();
}

class _TripGeneratingScreenState extends ConsumerState<TripGeneratingScreen> {
  int _stepIndex = 0;
  Timer? _timer;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      _failed = false;
      _stepIndex = 0;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 600), (t) {
      if (_stepIndex < _steps.length - 1) {
        setState(() => _stepIndex++);
      }
    });

    final ai = ref.read(aiTripPlannerProvider);
    final repo = ref.read(tripRepositoryProvider);
    final tripsApi = ref.read(tripsApiRepoProvider);
    final user = ref.read(currentUserProvider);
    final logger = ref.read(eventLoggerProvider);

    logger.log('planner_submitted', payload: {
      'origin': widget.request.origin,
      'destination': widget.request.destination,
      'travellers': widget.request.travellers,
      'budgetInr': widget.request.budgetInr,
      'interests': widget.request.interests,
      'style': widget.request.travelStyle.name,
      'transport': widget.request.transport.name,
    });

    final GeneratedItinerary itinerary;
    try {
      await Future.delayed(const Duration(milliseconds: 1200));
      itinerary = await ai.generate(widget.request);
    } catch (_) {
      _timer?.cancel();
      if (!mounted) return;
      setState(() => _failed = true);
      return;
    }

    // Persist the trip to the backend so it shows up on any other device the
    // user signs into. Returns null id when the app is in mock/offline mode —
    // the local repo still holds the trip.
    final created = await tripsApi.createTrip(widget.request);
    final serverId = created.id;

    // Bulk-persist the client-generated itinerary items to the server-issued
    // trip days. Silent no-op when offline. We also stamp each day with its
    // server id so subsequent add/edit/remove operations can hit the backend.
    var finalItinerary = itinerary;
    if (serverId != null && created.days.isNotEmpty) {
      final payload = tripsApi.itineraryToBulkPayload(
        itinerary: itinerary,
        serverDays: created.days,
      );
      await tripsApi.bulkAddItems(tripId: serverId, items: payload);

      final byNumber = {for (final d in created.days) d.dayNumber: d.id};
      finalItinerary = itinerary.copyWith(
        days: [
          for (var i = 0; i < itinerary.days.length; i++)
            itinerary.days[i].copyWith(serverId: byNumber[i + 1]),
        ],
      );
    }

    _timer?.cancel();

    final trip = Trip(
      id: serverId ?? const Uuid().v4(),
      userId: user?.id ?? 'demo',
      request: widget.request,
      itinerary: finalItinerary,
      status: TripStatus.planned,
      createdAt: DateTime.now(),
    );
    await repo.add(trip);
    ref.read(tripsProvider.notifier).state = [
      trip,
      ...ref.read(tripsProvider),
    ];
    ref.read(notificationsProvider.notifier).push(
          category: AppNotificationCategory.trip,
          title: 'Trip ready · ${widget.request.destination}',
          body:
              '${itinerary.durationDays} days · ${itinerary.recommendedPlaces.length} places'
              '${itinerary.recommendedGuide != null ? " · guide ${itinerary.recommendedGuide!.guide.name} (${itinerary.recommendedGuide!.matchPercent}% match)" : ""}.',
        );
    if (!mounted) return;
    context.pushReplacement(AppRoutes.tripResult, extra: trip);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trip planner')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                NetworkErrorRetry(
                  title: "We couldn't build your trip",
                  message:
                      "The planner isn't reachable right now. Check your connection and try again.",
                  onRetry: _run,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Crafting your trip',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${widget.request.origin} → ${widget.request.destination}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 40),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < _steps.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              _StepDot(
                                  active: i <= _stepIndex,
                                  done: i < _stepIndex),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _steps[i],
                                  style: TextStyle(
                                    color: i <= _stepIndex
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.5),
                                    fontSize: 15,
                                    fontWeight: i == _stepIndex
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const Center(
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Runs on your device with mock AI · replace with your Python service.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final bool active;
  final bool done;
  const _StepDot({required this.active, required this.done});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: done ? Colors.white : Colors.white.withValues(alpha: 0.15),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: active ? 1 : 0.4),
          width: 1.6,
        ),
      ),
      child: done
          ? const Icon(Icons.check, size: 14, color: AppColors.primary)
          : null,
    );
  }
}
