enum RouteMode { fastest, cheapest, scenic, safetyFocused, balanced }

extension RouteModeLabel on RouteMode {
  String get label => switch (this) {
        RouteMode.fastest => 'Fastest',
        RouteMode.cheapest => 'Cheapest',
        RouteMode.scenic => 'Scenic',
        RouteMode.safetyFocused => 'Safety-focused',
        RouteMode.balanced => 'Balanced',
      };
}

class RouteLeg {
  final String mode; // train, taxi, walk, bus
  final String from;
  final String to;
  final Duration duration;
  final int costInr;
  final String? note;

  const RouteLeg({
    required this.mode,
    required this.from,
    required this.to,
    required this.duration,
    required this.costInr,
    this.note,
  });
}

class RouteOption {
  final String id;
  final RouteMode mode;
  final Duration totalDuration;
  final double distanceKm;
  final int totalCostInr;
  final int routeScore; // 0..100
  final int safetyScore; // 0..100
  final List<RouteLeg> legs;

  const RouteOption({
    required this.id,
    required this.mode,
    required this.totalDuration,
    required this.distanceKm,
    required this.totalCostInr,
    required this.routeScore,
    required this.safetyScore,
    required this.legs,
  });
}
