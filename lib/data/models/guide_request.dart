enum GuideRequestStatus { pending, accepted, rejected, cancelled }

GuideRequestStatus guideRequestStatusFrom(String? v) => switch (v) {
      'ACCEPTED' => GuideRequestStatus.accepted,
      'REJECTED' => GuideRequestStatus.rejected,
      'CANCELLED' => GuideRequestStatus.cancelled,
      _ => GuideRequestStatus.pending,
    };

/// A guide-side view of an incoming request from a tourist.
class GuideRequest {
  final String id;
  final String touristName;
  final String? touristAvatar;
  final DateTime requestedDate;
  final String? message;
  final GuideRequestStatus status;
  final String? tripOrigin;
  final String? tripDestination;
  final DateTime? tripStart;
  final DateTime? tripEnd;

  const GuideRequest({
    required this.id,
    required this.touristName,
    this.touristAvatar,
    required this.requestedDate,
    this.message,
    required this.status,
    this.tripOrigin,
    this.tripDestination,
    this.tripStart,
    this.tripEnd,
  });

  GuideRequest copyWith({GuideRequestStatus? status}) => GuideRequest(
        id: id,
        touristName: touristName,
        touristAvatar: touristAvatar,
        requestedDate: requestedDate,
        message: message,
        status: status ?? this.status,
        tripOrigin: tripOrigin,
        tripDestination: tripDestination,
        tripStart: tripStart,
        tripEnd: tripEnd,
      );
}
