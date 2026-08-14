import '../../data/models/route_option.dart';
import '../../data/models/trip.dart';

/// Fetches routing options between origin and destination.
///
/// In production this would call a routing API (Google, Mapbox, OSRM) and
/// then have Python ML re-rank them for personalization. The mock returns
/// pre-defined route options for Bangalore→Varkala.
abstract class RouteService {
  Future<List<RouteOption>> fetchRoutes(TripRequest request);
}
