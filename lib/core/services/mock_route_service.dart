import '../../data/models/route_option.dart';
import '../../data/models/trip.dart';
import 'route_service.dart';

class MockRouteService implements RouteService {
  @override
  Future<List<RouteOption>> fetchRoutes(TripRequest request) async {
    await Future.delayed(const Duration(milliseconds: 350));
    return const [
      RouteOption(
        id: 'route_train_direct',
        mode: RouteMode.balanced,
        totalDuration: Duration(hours: 15, minutes: 40),
        distanceKm: 815,
        totalCostInr: 1450,
        routeScore: 91,
        safetyScore: 88,
        legs: [
          RouteLeg(
            mode: 'train',
            from: 'Bangalore (SBC)',
            to: 'Varkala Sivagiri',
            duration: Duration(hours: 15, minutes: 10),
            costInr: 1350,
            note: 'Malabar Express',
          ),
          RouteLeg(
            mode: 'auto',
            from: 'Sivagiri',
            to: 'North Cliff',
            duration: Duration(minutes: 25),
            costInr: 100,
          ),
        ],
      ),
      RouteOption(
        id: 'route_flight_taxi',
        mode: RouteMode.fastest,
        totalDuration: Duration(hours: 4, minutes: 30),
        distanceKm: 820,
        totalCostInr: 6900,
        routeScore: 88,
        safetyScore: 86,
        legs: [
          RouteLeg(
            mode: 'flight',
            from: 'BLR',
            to: 'TRV',
            duration: Duration(hours: 1, minutes: 25),
            costInr: 5200,
          ),
          RouteLeg(
            mode: 'taxi',
            from: 'TRV',
            to: 'Varkala',
            duration: Duration(hours: 1, minutes: 25),
            costInr: 1700,
          ),
        ],
      ),
      RouteOption(
        id: 'route_bus_train',
        mode: RouteMode.cheapest,
        totalDuration: Duration(hours: 18, minutes: 30),
        distanceKm: 810,
        totalCostInr: 1050,
        routeScore: 78,
        safetyScore: 74,
        legs: [
          RouteLeg(
            mode: 'bus',
            from: 'Bangalore',
            to: 'Ernakulam',
            duration: Duration(hours: 12),
            costInr: 800,
          ),
          RouteLeg(
            mode: 'train',
            from: 'Ernakulam',
            to: 'Varkala',
            duration: Duration(hours: 5, minutes: 30),
            costInr: 250,
          ),
        ],
      ),
      RouteOption(
        id: 'route_train_scenic',
        mode: RouteMode.scenic,
        totalDuration: Duration(hours: 17, minutes: 20),
        distanceKm: 830,
        totalCostInr: 1650,
        routeScore: 86,
        safetyScore: 84,
        legs: [
          RouteLeg(
            mode: 'train',
            from: 'Bangalore (SBC)',
            to: 'Kollam (QLN)',
            duration: Duration(hours: 14, minutes: 40),
            costInr: 1200,
          ),
          RouteLeg(
            mode: 'train',
            from: 'Kollam',
            to: 'Varkala Sivagiri',
            duration: Duration(minutes: 30),
            costInr: 100,
          ),
          RouteLeg(
            mode: 'auto',
            from: 'Sivagiri',
            to: 'North Cliff',
            duration: Duration(minutes: 25),
            costInr: 350,
          ),
        ],
      ),
      RouteOption(
        id: 'route_train_safety',
        mode: RouteMode.safetyFocused,
        totalDuration: Duration(hours: 16, minutes: 10),
        distanceKm: 815,
        totalCostInr: 1700,
        routeScore: 90,
        safetyScore: 94,
        legs: [
          RouteLeg(
            mode: 'train',
            from: 'Bangalore (SBC)',
            to: 'Varkala Sivagiri',
            duration: Duration(hours: 15, minutes: 30),
            costInr: 1600,
            note: 'Reserved 2AC — well-lit coach',
          ),
          RouteLeg(
            mode: 'auto',
            from: 'Sivagiri',
            to: 'North Cliff',
            duration: Duration(minutes: 25),
            costInr: 100,
            note: 'Verified auto with SOS number',
          ),
        ],
      ),
    ];
  }
}
