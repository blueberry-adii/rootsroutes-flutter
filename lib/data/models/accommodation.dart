enum StayType { homestay, boutique, resort, hostel }

class Accommodation {
  final String id;
  final String name;
  final StayType type;
  final String imageUrl;
  final String location;
  final int pricePerNightInr;
  final double rating;
  final List<String> amenities;
  final bool isVerified;
  final bool isCommunity;
  final String description;

  const Accommodation({
    required this.id,
    required this.name,
    required this.type,
    required this.imageUrl,
    required this.location,
    required this.pricePerNightInr,
    required this.rating,
    required this.amenities,
    required this.isVerified,
    required this.isCommunity,
    required this.description,
  });
}
