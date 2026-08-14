import '../models/destination.dart';

const _varkalaCliff =
    'https://images.unsplash.com/photo-1621331021711-49c1e988e4c1?w=1200';
const _papanasam =
    'https://images.unsplash.com/photo-1583373834259-46cc92173cb7?w=1200';
const _kappil =
    'https://images.unsplash.com/photo-1590523277543-a94d2e4eb00b?w=1200';
const _kovalam =
    'https://images.unsplash.com/photo-1587923178810-27dec36ebd7e?w=1200';
const _alleppey =
    'https://images.unsplash.com/photo-1602216056096-3b40cc0c9944?w=1200';
const _kochi =
    'https://images.unsplash.com/photo-1615836245337-f5b9b2303f10?w=1200';
const _janardanaTemple =
    'https://images.unsplash.com/photo-1580500550469-4e9b1c4b5e1a?w=1200';
const _sivagiri =
    'https://images.unsplash.com/photo-1600431521340-491eca880813?w=1200';
const _anjengoFort =
    'https://images.unsplash.com/photo-1580524953-1d99a4a3fda1?w=1200';
const _kaduvayilTemple =
    'https://images.unsplash.com/photo-1621331021711-49c1e988e4c1?w=1200';

class MockDestinations {
  MockDestinations._();

  static const List<Destination> destinations = [
    Destination(
      id: 'dest_varkala',
      name: 'Varkala',
      region: 'Kerala, India',
      tagline: 'Cliffs, beaches & Ayurveda',
      description:
          'A laid-back coastal town on Kerala\'s southern coast, famous for its dramatic red cliffs overlooking the Arabian Sea, mineral springs and centuries-old temples.',
      imageUrl: _varkalaCliff,
      lat: 8.7333,
      lng: 76.7167,
      categories: ['Beach', 'Nature', 'Spirituality', 'Food'],
      rating: 4.7,
      rootsScore: 92,
      safetyScore: 88,
    ),
    Destination(
      id: 'dest_kappil',
      name: 'Kappil',
      region: 'Kerala, India',
      tagline: 'Where a lake meets the sea',
      description:
          'A serene beach and backwater 8km north of Varkala where the Kappil lake merges into the Arabian Sea.',
      imageUrl: _kappil,
      lat: 8.7833,
      lng: 76.6833,
      categories: ['Beach', 'Nature', 'Photography'],
      rating: 4.5,
      rootsScore: 85,
      safetyScore: 82,
    ),
    Destination(
      id: 'dest_kovalam',
      name: 'Kovalam',
      region: 'Kerala, India',
      tagline: 'Crescent beaches near the capital',
      description:
          'A world-famous beach town near Thiruvananthapuram with a natural bay perfect for swimming and sunsets.',
      imageUrl: _kovalam,
      lat: 8.4004,
      lng: 76.9787,
      categories: ['Beach', 'Food', 'Nightlife'],
      rating: 4.5,
      rootsScore: 78,
      safetyScore: 84,
    ),
    Destination(
      id: 'dest_alleppey',
      name: 'Alleppey',
      region: 'Kerala, India',
      tagline: 'Backwater capital of India',
      description:
          'Palm-fringed backwaters, houseboats and paddy fields — a slow, soulful side of Kerala.',
      imageUrl: _alleppey,
      lat: 9.4981,
      lng: 76.3388,
      categories: ['Nature', 'Culture', 'Photography'],
      rating: 4.6,
      rootsScore: 90,
      safetyScore: 85,
    ),
    Destination(
      id: 'dest_kochi',
      name: 'Kochi',
      region: 'Kerala, India',
      tagline: 'Spice port with colonial soul',
      description:
          'A historic port city blending Chinese fishing nets, Portuguese churches, Dutch palaces and modern art biennales.',
      imageUrl: _kochi,
      lat: 9.9312,
      lng: 76.2673,
      categories: ['Culture', 'History', 'Food'],
      rating: 4.5,
      rootsScore: 84,
      safetyScore: 86,
    ),
  ];

  static Destination byId(String id) =>
      destinations.firstWhere((d) => d.id == id);

  static final List<PlaceOfInterest> varkalaPlaces = [
    const PlaceOfInterest(
      id: 'place_varkala_cliff',
      destinationId: 'dest_varkala',
      name: 'Varkala Cliff (North Cliff)',
      category: 'Viewpoint',
      imageUrl: _varkalaCliff,
      rating: 4.8,
      visitDuration: Duration(hours: 2),
      bestTime: 'Sunset',
      approxCostInr: 0,
      lat: 8.7355,
      lng: 76.7062,
      description:
          'Iconic red laterite cliffs with cafes, shacks and panoramic sea views.',
      safetyScore: 88,
      rootsScore: 90,
    ),
    const PlaceOfInterest(
      id: 'place_papanasam',
      destinationId: 'dest_varkala',
      name: 'Papanasam Beach',
      category: 'Beach',
      imageUrl: _papanasam,
      rating: 4.7,
      visitDuration: Duration(hours: 2),
      bestTime: 'Morning',
      approxCostInr: 0,
      lat: 8.7333,
      lng: 76.7089,
      description:
          'Believed to wash away sins; calm mornings and safe swimming zones.',
      safetyScore: 85,
      rootsScore: 88,
    ),
    const PlaceOfInterest(
      id: 'place_janardana',
      destinationId: 'dest_varkala',
      name: 'Janardanaswamy Temple',
      category: 'Temple',
      imageUrl: _janardanaTemple,
      rating: 4.6,
      visitDuration: Duration(minutes: 45),
      bestTime: 'Morning',
      approxCostInr: 0,
      lat: 8.7343,
      lng: 76.7099,
      description:
          '2000-year-old Vishnu temple perched on a hillock beside Papanasam beach.',
      safetyScore: 92,
      rootsScore: 87,
    ),
    const PlaceOfInterest(
      id: 'place_sivagiri',
      destinationId: 'dest_varkala',
      name: 'Sivagiri Mutt',
      category: 'Heritage',
      imageUrl: _sivagiri,
      rating: 4.5,
      visitDuration: Duration(hours: 1),
      bestTime: 'Morning',
      approxCostInr: 0,
      lat: 8.7392,
      lng: 76.7213,
      description:
          'Pilgrimage centre of social reformer Sree Narayana Guru.',
      safetyScore: 90,
      rootsScore: 82,
    ),
    const PlaceOfInterest(
      id: 'place_kappil_beach',
      destinationId: 'dest_varkala',
      name: 'Kappil Beach & Backwaters',
      category: 'Nature',
      imageUrl: _kappil,
      rating: 4.5,
      visitDuration: Duration(hours: 2),
      bestTime: 'Late afternoon',
      approxCostInr: 200,
      lat: 8.7833,
      lng: 76.6833,
      description:
          'A quiet stretch where lake meets sea — take a canoe ride through backwaters.',
      safetyScore: 78,
      rootsScore: 88,
    ),
    const PlaceOfInterest(
      id: 'place_anjengo',
      destinationId: 'dest_varkala',
      name: 'Anjengo Fort',
      category: 'History',
      imageUrl: _anjengoFort,
      rating: 4.3,
      visitDuration: Duration(hours: 1),
      bestTime: 'Late afternoon',
      approxCostInr: 25,
      lat: 8.6699,
      lng: 76.7719,
      description:
          'The first English East India Company signalling station in Kerala.',
      safetyScore: 85,
      rootsScore: 80,
    ),
    const PlaceOfInterest(
      id: 'place_kaduvayil',
      destinationId: 'dest_varkala',
      name: 'Kaduvayil Thangal Shrine',
      category: 'Culture',
      imageUrl: _kaduvayilTemple,
      rating: 4.4,
      visitDuration: Duration(minutes: 45),
      bestTime: 'Morning',
      approxCostInr: 0,
      lat: 8.7290,
      lng: 76.7405,
      description: 'A locally revered shrine — quiet and rarely crowded.',
      safetyScore: 88,
      rootsScore: 82,
    ),
  ];
}
