import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/api_client.dart';
import 'providers.dart';

/// Fire-and-forget analytics/event logger.
///
/// Every non-trivial user action calls [log] with a short type + optional
/// payload. Backend appends the row to `EventLog` and the ML team can mine
/// it later. Writes are batched (2s debounce or 20 events) so we don't
/// hammer the network — but always flushed before the app leaves memory.
class EventLogger {
  final ApiClient? _api;
  final bool _live;
  final List<Map<String, dynamic>> _buffer = [];
  Timer? _flushTimer;

  EventLogger({ApiClient? api, bool live = false})
      : _api = api,
        _live = live && api != null;

  /// Log a user event. `type` is a short label, `payload` is any JSON.
  void log(String type, {Map<String, dynamic>? payload}) {
    _buffer.add({
      'type': type,
      'payload': payload ?? const {},
      'clientAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (_buffer.length >= 20) {
      unawaited(flush());
    } else {
      _flushTimer?.cancel();
      _flushTimer = Timer(const Duration(seconds: 2), () => unawaited(flush()));
    }
  }

  /// Force-flush the buffer. Safe to call any time.
  Future<void> flush() async {
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_buffer.isEmpty) return;
    if (!_live || _api == null) {
      _buffer.clear();
      return;
    }
    // Copy + clear before the network call so a slow request doesn't drop
    // events queued in the meantime.
    final batch = List<Map<String, dynamic>>.from(_buffer);
    _buffer.clear();
    try {
      await _api.post('/events/batch', body: {'events': batch});
    } catch (_) {
      // Silent — analytics never blocks the UX. Optionally we could
      // re-queue, but for a hackathon backlog we accept losses.
    }
  }
}

final eventLoggerProvider = Provider<EventLogger>((ref) {
  final live = ref.watch(apiLiveProvider);
  return EventLogger(
    api: live ? ref.watch(apiClientProvider) : null,
    live: live,
  );
});
