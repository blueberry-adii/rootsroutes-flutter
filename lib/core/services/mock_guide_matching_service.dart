import '../../data/mock/mock_guides.dart';
import '../../data/models/guide.dart';
import '../../data/models/trip.dart';
import 'guide_matching_service.dart';

class MockGuideMatchingService implements GuideMatchingService {
  @override
  Future<List<GuideMatch>> match(TripRequest request) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final scored = MockGuides.all.map((g) => _scoreGuide(g, request)).toList()
      ..sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    return scored;
  }

  GuideMatch _scoreGuide(LocalGuide g, TripRequest r) {
    final reasons = <String>[];
    int score = 40;

    if (g.languages.contains('English')) {
      score += 10;
      reasons.add('Speaks your language');
    }

    final wantedInterests = r.interests.map(_stripPlural).toSet();
    final overlap = g.expertise.toSet().intersection(wantedInterests);
    if (overlap.isNotEmpty) {
      score += 5 * overlap.length;
      reasons.add('Matches interests: ${overlap.join(', ')}');
    }

    final dailyBudget = r.budgetInr ~/ r.durationDays.clamp(1, 30);
    if (g.pricePerDayInr <= dailyBudget) {
      score += 8;
      reasons.add('Fits your budget');
    }

    if (g.isVerified) {
      score += 8;
      if (r.safety.preferVerifiedGuides) reasons.add('Verified');
    }

    if (r.safety.preferWomenGuides && g.isWoman) {
      score += 12;
      reasons.add('Woman guide (per your preference)');
    } else if (r.safety.preferWomenGuides && !g.isWoman) {
      score -= 12;
    }

    if (g.availableForDemoDates) {
      score += 6;
      reasons.add('Available for your dates');
    }

    score += ((g.rating - 4.0) * 10).round();
    return GuideMatch(
      guide: g,
      matchPercent: score.clamp(30, 99),
      reasons: reasons,
    );
  }

  String _stripPlural(String s) {
    final lower = s.toLowerCase();
    if (lower.endsWith('es')) return s.substring(0, s.length - 2);
    if (lower.endsWith('s')) return s.substring(0, s.length - 1);
    return s;
  }
}
