import '../../data/models/itinerary.dart';
import '../../data/models/trip.dart';

/// Abstract interface for AI trip planning.
///
/// The mock implementation returns synthesized data. In production, wire an
/// implementation that POSTs [TripRequest.toApiPayload] to your Python service
/// (e.g. `POST /ai/generate-itinerary`) and parses the response into a
/// [GeneratedItinerary]. Flutter should NOT contain ML logic.
abstract class AiTripPlannerService {
  Future<GeneratedItinerary> generate(TripRequest request);
}
