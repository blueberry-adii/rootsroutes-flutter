import '../../data/models/guide.dart';
import '../../data/models/trip.dart';

/// Abstract interface for AI-based guide matching.
///
/// In production, POSTs the [TripRequest] and returns ranked [GuideMatch]es
/// from the Python service. The mock uses simple rule-based scoring.
abstract class GuideMatchingService {
  Future<List<GuideMatch>> match(TripRequest request);
}
