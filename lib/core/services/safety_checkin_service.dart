import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'location_service.dart';
import 'notifications_controller.dart';
import 'providers.dart';

/// Hourly safety pulse.
///
/// Runs while the app is in the foreground and a live user is signed in.
/// Every hour we:
///   1. try to fetch the user's location,
///   2. POST /safety/checkin — server creates a SAFETY notification with
///      the current risk snapshot + closest emergency point,
///   3. hydrate the notifications feed so the new row appears in the bell.
///
/// Fires an immediate first tick 15s after start so a fresh session sees
/// its "you're in a low-risk area" ping without waiting the full hour.
class SafetyCheckInScheduler {
  final Ref _ref;
  Timer? _timer;
  Timer? _initial;
  bool _running = false;

  SafetyCheckInScheduler(this._ref);

  void start() {
    if (_running) return;
    _running = true;
    _initial =
        Timer(const Duration(seconds: 15), () => unawaited(_tick()));
    _timer = Timer.periodic(
      const Duration(hours: 1),
      (_) => unawaited(_tick()),
    );
  }

  void stop() {
    _timer?.cancel();
    _initial?.cancel();
    _timer = null;
    _initial = null;
    _running = false;
  }

  Future<void> _tick() async {
    final safety = _ref.read(safetyApiRepoProvider);
    if (!safety.live) return;

    final loc =
        await _ref.read(locationServiceProvider).getCurrentLocation();
    // Even without location the server can still create a general safety
    // ping — but we skip in that case to keep notifications specific.
    if (!loc.hasCoordinates) return;

    final ok = await safety.hourlyCheckin(
      latitude: loc.latitude!,
      longitude: loc.longitude!,
    );
    if (!ok) return;

    // Pull the new notification into the feed / bell badge.
    await _ref.read(notificationsProvider.notifier).hydrate();
  }
}

final safetyCheckInSchedulerProvider =
    Provider<SafetyCheckInScheduler>((ref) => SafetyCheckInScheduler(ref));
