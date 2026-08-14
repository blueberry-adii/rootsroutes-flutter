/// A window of time a guide is available. Server-issued id + range.
class AvailabilitySlot {
  final String id;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isAvailable;

  const AvailabilitySlot({
    required this.id,
    required this.startsAt,
    required this.endsAt,
    this.isAvailable = true,
  });
}
