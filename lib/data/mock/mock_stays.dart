import '../models/accommodation.dart';

class MockStays {
  MockStays._();

  static const List<Accommodation> all = [
    Accommodation(
      id: 'stay_cliff_homestay',
      name: 'Anjali Cliff Homestay',
      type: StayType.homestay,
      imageUrl:
          'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=1200',
      location: 'North Cliff, Varkala',
      pricePerNightInr: 1800,
      rating: 4.8,
      amenities: ['Free breakfast', 'Sea view', 'Wi-Fi', 'Verified host'],
      isVerified: true,
      isCommunity: true,
      description:
          'A three-room family homestay with terrace sea view and home-cooked Kerala breakfast.',
    ),
    Accommodation(
      id: 'stay_ocean_boutique',
      name: 'Cliff Edge Boutique',
      type: StayType.boutique,
      imageUrl:
          'https://images.unsplash.com/photo-1582719508461-905c673771fd?w=1200',
      location: 'North Cliff, Varkala',
      pricePerNightInr: 3200,
      rating: 4.7,
      amenities: ['Pool', 'AC', 'Restaurant', 'Airport transfer'],
      isVerified: true,
      isCommunity: false,
      description: 'Boutique 12-room stay with an infinity pool over the sea.',
    ),
    Accommodation(
      id: 'stay_beachfront_hostel',
      name: 'Papanasam Backpackers',
      type: StayType.hostel,
      imageUrl:
          'https://images.unsplash.com/photo-1445019980597-93fa8acb246c?w=1200',
      location: 'Papanasam Beach, Varkala',
      pricePerNightInr: 650,
      rating: 4.4,
      amenities: ['Dorm', 'Common kitchen', 'Wi-Fi'],
      isVerified: true,
      isCommunity: false,
      description: '10-bed dorm plus 3 privates, 3 min walk to the beach.',
    ),
    Accommodation(
      id: 'stay_ayurveda_resort',
      name: 'Sree Ayurveda Retreat',
      type: StayType.resort,
      imageUrl:
          'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=1200',
      location: 'Odayam, Varkala',
      pricePerNightInr: 5500,
      rating: 4.8,
      amenities: ['Yoga', 'Ayurveda', 'Pool', 'Restaurant'],
      isVerified: true,
      isCommunity: false,
      description: 'Traditional 15-day panchakarma or short stays.',
    ),
    Accommodation(
      id: 'stay_kappil_homestay',
      name: 'Kappil Lakeview Homestay',
      type: StayType.homestay,
      imageUrl:
          'https://images.unsplash.com/photo-1568495248636-6432b97bd949?w=1200',
      location: 'Kappil',
      pricePerNightInr: 1400,
      rating: 4.6,
      amenities: ['Lake view', 'Canoe included', 'Home-cooked meals'],
      isVerified: true,
      isCommunity: true,
      description: 'A small family homestay with lake views and canoes.',
    ),
    Accommodation(
      id: 'stay_sivagiri_stay',
      name: 'Sivagiri Heritage Stay',
      type: StayType.homestay,
      imageUrl:
          'https://images.unsplash.com/photo-1571003123894-1f0594d2b5d9?w=1200',
      location: 'Sivagiri, Varkala',
      pricePerNightInr: 1600,
      rating: 4.5,
      amenities: ['Heritage rooms', 'Breakfast', 'Wi-Fi'],
      isVerified: true,
      isCommunity: true,
      description: 'A quiet heritage stay near Sivagiri Mutt.',
    ),
    Accommodation(
      id: 'stay_south_cliff',
      name: 'South Cliff Rooms',
      type: StayType.boutique,
      imageUrl:
          'https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?w=1200',
      location: 'South Cliff, Varkala',
      pricePerNightInr: 2200,
      rating: 4.5,
      amenities: ['AC', 'Sea view', 'Cafe'],
      isVerified: true,
      isCommunity: false,
      description: '8 rooms on the quieter South Cliff.',
    ),
    Accommodation(
      id: 'stay_odayam',
      name: 'Odayam Palm Villas',
      type: StayType.resort,
      imageUrl:
          'https://images.unsplash.com/photo-1590490360182-c33d57733427?w=1200',
      location: 'Odayam, Varkala',
      pricePerNightInr: 4200,
      rating: 4.6,
      amenities: ['Pool', 'Restaurant', 'AC', 'Beach access'],
      isVerified: true,
      isCommunity: false,
      description: 'Private villas 3 minutes from Odayam beach.',
    ),
    Accommodation(
      id: 'stay_paradiso',
      name: 'Cliff Paradiso Homestay',
      type: StayType.homestay,
      imageUrl:
          'https://images.unsplash.com/photo-1587985064135-0366536eab42?w=1200',
      location: 'North Cliff, Varkala',
      pricePerNightInr: 1500,
      rating: 4.4,
      amenities: ['Sea view', 'Breakfast', 'Wi-Fi'],
      isVerified: false,
      isCommunity: true,
      description: 'Small budget homestay near cliff cafes.',
    ),
    Accommodation(
      id: 'stay_helipad',
      name: 'Helipad View Homestay',
      type: StayType.homestay,
      imageUrl:
          'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=1200',
      location: 'Varkala Helipad Road',
      pricePerNightInr: 1300,
      rating: 4.3,
      amenities: ['Wi-Fi', 'Home-cooked meals'],
      isVerified: true,
      isCommunity: true,
      description: 'A quiet homestay 10 min from the cliff, run by a retired couple.',
    ),
  ];
}
