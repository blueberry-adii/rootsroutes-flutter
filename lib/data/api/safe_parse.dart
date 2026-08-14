import 'package:flutter/foundation.dart';

/// Best-effort mapper — a bad row is skipped (with a `debugPrint` in dev)
/// instead of taking the whole list down. Use this everywhere we `.map()`
/// backend rows into domain models.
List<T> safeParseList<T>(
  List<dynamic> raw,
  T Function(Map<String, dynamic>) parse, {
  String? tag,
}) {
  final out = <T>[];
  for (final item in raw) {
    if (item is! Map<String, dynamic>) continue;
    try {
      out.add(parse(item));
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint(
            '[safeParseList${tag != null ? ' · $tag' : ''}] skipping row: $e');
        debugPrintStack(stackTrace: stack, maxFrames: 3);
      }
    }
  }
  return out;
}
