import '../models/experience.dart';

class MockExperiences {
  MockExperiences._();

  static const List<LocalExperience> all = [
    LocalExperience(
      id: 'exp_sunset_kathakali',
      name: 'Sunset Kathakali performance',
      category: 'Cultural Experience',
      provider: 'Sivagiri Cultural Centre',
      imageUrl:
          'https://images.unsplash.com/photo-1590452224879-867ddca5be09?w=1200',
      duration: Duration(hours: 2),
      priceInr: 450,
      rating: 4.7,
      rootsScore: 92,
      description:
          'Watch a 300-year-old Kerala art form performed live with make-up demonstration.',
    ),
    LocalExperience(
      id: 'exp_fishing',
      name: 'Sunrise fishing with local crew',
      category: 'Fishing Experience',
      provider: 'Arun\'s Fishing Co-op',
      imageUrl:
          'https://images.unsplash.com/photo-1508615039623-a25605d2b022?w=1200',
      duration: Duration(hours: 3),
      priceInr: 900,
      rating: 4.6,
      rootsScore: 90,
      description:
          'Cast nets at dawn with a family who\'s been fishing this coast for 4 generations.',
    ),
    LocalExperience(
      id: 'exp_market_walk',
      name: 'Varkala market food walk',
      category: 'Local Food',
      provider: 'Sneha\'s Kitchen',
      imageUrl:
          'https://images.unsplash.com/photo-1567337710282-00832b415979?w=1200',
      duration: Duration(hours: 2),
      priceInr: 700,
      rating: 4.8,
      rootsScore: 94,
      description:
          '8 stops. Puttu, karimeen, banana chips and hidden filter coffee joints.',
    ),
    LocalExperience(
      id: 'exp_cooking_class',
      name: 'Kerala home cooking class',
      category: 'Local Food',
      provider: 'Sneha\'s Kitchen',
      imageUrl:
          'https://images.unsplash.com/photo-1556910103-1c02745aae4d?w=1200',
      duration: Duration(hours: 3),
      priceInr: 1200,
      rating: 4.9,
      rootsScore: 95,
      description:
          'Cook a full sadya lunch with a Varkala family in their kitchen.',
    ),
    LocalExperience(
      id: 'exp_ayurveda',
      name: 'Classical Ayurveda massage',
      category: 'Traditional Activities',
      provider: 'Sree Ayurveda',
      imageUrl:
          'https://images.unsplash.com/photo-1600334129128-685c5582fd35?w=1200',
      duration: Duration(hours: 1, minutes: 30),
      priceInr: 1500,
      rating: 4.7,
      rootsScore: 86,
      description: '90 minutes of Abhyanga with dosha consultation.',
    ),
    LocalExperience(
      id: 'exp_village_walk',
      name: 'Fisher village walk',
      category: 'Village Walk',
      provider: 'Manu Heritage Walks',
      imageUrl:
          'https://images.unsplash.com/photo-1580655653885-65763b2597d0?w=1200',
      duration: Duration(hours: 2),
      priceInr: 500,
      rating: 4.5,
      rootsScore: 88,
      description:
          'A slow walk through a coastal village — toddy shops, boat yards, coir workshops.',
    ),
    LocalExperience(
      id: 'exp_backwater_canoe',
      name: 'Kappil backwater canoe',
      category: 'Nature Experiences',
      provider: 'Ravi\'s Canoes',
      imageUrl:
          'https://images.unsplash.com/photo-1602216056096-3b40cc0c9944?w=1200',
      duration: Duration(hours: 2),
      priceInr: 800,
      rating: 4.6,
      rootsScore: 91,
      description: 'A quiet two-person canoe through Kappil lake and mangroves.',
    ),
    LocalExperience(
      id: 'exp_yoga_cliff',
      name: 'Sunrise yoga on the cliff',
      category: 'Traditional Activities',
      provider: 'Priya Yoga',
      imageUrl:
          'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?w=1200',
      duration: Duration(hours: 1, minutes: 15),
      priceInr: 400,
      rating: 4.8,
      rootsScore: 84,
      description: 'A gentle Hatha class with the sea below and sun rising behind.',
    ),
    LocalExperience(
      id: 'exp_temple_history',
      name: 'Janardanaswamy temple history walk',
      category: 'Cultural Experience',
      provider: 'Kiran Heritage',
      imageUrl:
          'https://images.unsplash.com/photo-1580500550469-4e9b1c4b5e1a?w=1200',
      duration: Duration(hours: 1),
      priceInr: 350,
      rating: 4.4,
      rootsScore: 80,
      description: '2000 years of temple history told through carvings.',
    ),
    LocalExperience(
      id: 'exp_photography',
      name: 'Cliff sunset photography walk',
      category: 'Photography',
      provider: 'Dev Photo Walks',
      imageUrl:
          'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?w=1200',
      duration: Duration(hours: 2),
      priceInr: 700,
      rating: 4.5,
      rootsScore: 78,
      description: 'Golden hour walk with composition tips for any camera.',
    ),
    LocalExperience(
      id: 'exp_night_market',
      name: 'Cliff-side night market',
      category: 'Local Markets',
      provider: 'Varkala Local Market Assoc.',
      imageUrl:
          'https://images.unsplash.com/photo-1489367874814-f5d040621dd8?w=1200',
      duration: Duration(hours: 2),
      priceInr: 0,
      rating: 4.3,
      rootsScore: 82,
      description: 'Handmade jewellery, block prints and street food from 6pm.',
    ),
    LocalExperience(
      id: 'exp_toddy_tapping',
      name: 'Toddy tapping demonstration',
      category: 'Traditional Activities',
      provider: 'Village Co-op',
      imageUrl:
          'https://images.unsplash.com/photo-1524492412937-b28074a5d7da?w=1200',
      duration: Duration(hours: 1, minutes: 30),
      priceInr: 400,
      rating: 4.4,
      rootsScore: 90,
      description: 'Watch coconut palm sap harvested the traditional way.',
    ),
    LocalExperience(
      id: 'exp_coir_workshop',
      name: 'Coir weaving workshop',
      category: 'Traditional Activities',
      provider: 'Women\'s Coir Society',
      imageUrl:
          'https://images.unsplash.com/photo-1567016520496-1ebeb464d5d0?w=1200',
      duration: Duration(hours: 2),
      priceInr: 600,
      rating: 4.5,
      rootsScore: 92,
      description: 'A women-run co-op teaches you to weave coconut coir.',
    ),
    LocalExperience(
      id: 'exp_seafood_shack',
      name: 'Family-run seafood dinner',
      category: 'Local Food',
      provider: 'Chetti\'s Shack',
      imageUrl:
          'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=1200',
      duration: Duration(hours: 2),
      priceInr: 900,
      rating: 4.7,
      rootsScore: 88,
      description: 'The catch of the day, grilled on the beach, with kappa.',
    ),
    LocalExperience(
      id: 'exp_sunset_boat',
      name: 'Sunset boat off Papanasam',
      category: 'Nature Experiences',
      provider: 'Papanasam Boat Assoc.',
      imageUrl:
          'https://images.unsplash.com/photo-1519046904884-53103b34b206?w=1200',
      duration: Duration(hours: 1, minutes: 30),
      priceInr: 800,
      rating: 4.6,
      rootsScore: 82,
      description: 'A gentle 90 minute sunset ride with dolphins in season.',
    ),
  ];
}
