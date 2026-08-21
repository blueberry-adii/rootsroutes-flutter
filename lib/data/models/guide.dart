class LocalGuide {
  final String id;
  final String userId;
  final String name;
  final String location;
  final String bio;
  final String photoUrl;
  final List<String> languages;
  final List<String> expertise;
  final int yearsExperience;
  final int pricePerDayInr;
  final double rating;
  final int reviewsCount;
  final bool isVerified;
  final bool isWoman;
  final bool availableForDemoDates;
  final bool isDemo;

  const LocalGuide({
    required this.id,
    this.userId = '',
    required this.name,
    required this.location,
    required this.bio,
    required this.photoUrl,
    required this.languages,
    required this.expertise,
    required this.yearsExperience,
    required this.pricePerDayInr,
    required this.rating,
    required this.reviewsCount,
    required this.isVerified,
    required this.isWoman,
    required this.availableForDemoDates,
    this.isDemo = true,
  });
}

class GuideMatch {
  final LocalGuide guide;
  final int matchPercent;
  final List<String> reasons;

  const GuideMatch({
    required this.guide,
    required this.matchPercent,
    required this.reasons,
  });
}
