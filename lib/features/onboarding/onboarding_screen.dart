import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/models/tourist_preferences.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  final int _total = 5;

  // Local state
  TravelStyle _style = TravelStyle.solo;
  Set<String> _interests = {'Beaches', 'Food', 'Culture'};
  BudgetTier _budget = BudgetTier.moderate;
  TransportPref _transport = TransportPref.train;
  SafetyPreferences _safety = const SafetyPreferences();

  void _next() {
    if (_index < _total - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _submit();
    }
  }

  void _submit() {
    final controller = ref.read(touristPreferencesProvider.notifier);
    controller.setStyle(_style);
    controller.setInterests(_interests.toList());
    controller.setBudgetTier(_budget);
    controller.setTransport(_transport);
    controller.setSafety(_safety);
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _index > 0
            ? IconButton(
                onPressed: () => _controller.previousPage(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut),
                icon: const Icon(Icons.arrow_back),
              )
            : const SizedBox.shrink(),
        actions: [
          TextButton(onPressed: _submit, child: const Text('Skip')),
        ],
      ),
      body: Column(
        children: [
          _StepIndicator(current: _index, total: _total),
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (i) => setState(() => _index = i),
              children: [
                _StylePage(
                  value: _style,
                  onChange: (v) => setState(() => _style = v),
                ),
                _InterestsPage(
                  values: _interests,
                  onChange: (v) => setState(() => _interests = v),
                ),
                _BudgetPage(
                  value: _budget,
                  onChange: (v) => setState(() => _budget = v),
                ),
                _TransportPage(
                  value: _transport,
                  onChange: (v) => setState(() => _transport = v),
                ),
                _SafetyPage(
                  value: _safety,
                  onChange: (v) => setState(() => _safety = v),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: PrimaryButton(
              label: _index == _total - 1 ? 'Finish' : 'Continue',
              onPressed: _next,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int current;
  final int total;
  const _StepIndicator({required this.current, required this.total});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: Row(
        children: List.generate(total, (i) {
          final active = i <= current;
          return Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
              decoration: BoxDecoration(
                color: active ? context.rr.primary : context.rr.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _PageScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const _PageScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(color: context.rr.textSecondary)),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }
}

class _StylePage extends StatelessWidget {
  final TravelStyle value;
  final ValueChanged<TravelStyle> onChange;
  const _StylePage({required this.value, required this.onChange});
  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: 'Travel style',
      subtitle: 'Who\'s coming?',
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: TravelStyle.values.map((s) {
          final selected = s == value;
          return ChoiceChip(
            label: Text(_label(s)),
            selected: selected,
            onSelected: (_) => onChange(s),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            selectedColor: context.rr.primarySoft,
            labelStyle: TextStyle(
              color: selected ? context.rr.primary : context.rr.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          );
        }).toList(),
      ),
    );
  }

  String _label(TravelStyle s) => switch (s) {
        TravelStyle.solo => 'Solo',
        TravelStyle.couple => 'Couple',
        TravelStyle.family => 'Family',
        TravelStyle.friends => 'Friends',
        TravelStyle.group => 'Group',
      };
}

class _InterestsPage extends StatelessWidget {
  final Set<String> values;
  final ValueChanged<Set<String>> onChange;
  const _InterestsPage({required this.values, required this.onChange});
  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: 'What do you enjoy?',
      subtitle: 'Pick anything that interests you.',
      child: Wrap(
        spacing: 8,
        runSpacing: 10,
        children: kAllInterests.map((i) {
          final selected = values.contains(i);
          return FilterChip(
            label: Text(i),
            selected: selected,
            onSelected: (v) {
              final s = {...values};
              v ? s.add(i) : s.remove(i);
              onChange(s);
            },
            selectedColor: context.rr.primarySoft,
            labelStyle: TextStyle(
              color: selected ? context.rr.primary : context.rr.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BudgetPage extends StatelessWidget {
  final BudgetTier value;
  final ValueChanged<BudgetTier> onChange;
  const _BudgetPage({required this.value, required this.onChange});
  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: 'What\'s your usual budget?',
      subtitle: 'You can override for any specific trip.',
      child: Column(
        children: BudgetTier.values.map((b) {
          final selected = b == value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => onChange(b),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color:
                      selected ? context.rr.primarySoft : context.rr.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: selected
                          ? context.rr.primary
                          : context.rr.divider),
                ),
                child: Row(
                  children: [
                    Icon(_icon(b),
                        color: selected
                            ? context.rr.primary
                            : context.rr.textSecondary),
                    const SizedBox(width: 12),
                    Text(_label(b),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const Spacer(),
                    if (selected)
                      Icon(Icons.check_circle, color: context.rr.primary),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _icon(BudgetTier b) => switch (b) {
        BudgetTier.budget => Icons.savings_outlined,
        BudgetTier.moderate => Icons.attach_money_outlined,
        BudgetTier.premium => Icons.diamond_outlined,
      };
  String _label(BudgetTier b) => switch (b) {
        BudgetTier.budget => 'Budget · under ₹5,000/trip',
        BudgetTier.moderate => 'Moderate · ₹5,000 – 15,000/trip',
        BudgetTier.premium => 'Premium · ₹15,000+/trip',
      };
}

class _TransportPage extends StatelessWidget {
  final TransportPref value;
  final ValueChanged<TransportPref> onChange;
  const _TransportPage({required this.value, required this.onChange});
  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: 'How do you like to travel?',
      subtitle: 'We\'ll prefer this in your itineraries.',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: TransportPref.values.map((t) {
          final selected = t == value;
          return ChoiceChip(
            selected: selected,
            onSelected: (_) => onChange(t),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icon(t),
                    size: 16,
                    color: selected
                        ? context.rr.primary
                        : context.rr.textSecondary),
                const SizedBox(width: 6),
                Text(_label(t)),
              ],
            ),
            selectedColor: context.rr.primarySoft,
            labelStyle: TextStyle(
              color: selected ? context.rr.primary : context.rr.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _icon(TransportPref t) => switch (t) {
        TransportPref.train => Icons.train,
        TransportPref.bus => Icons.directions_bus,
        TransportPref.car => Icons.directions_car,
        TransportPref.bike => Icons.two_wheeler,
        TransportPref.publicTransport => Icons.transit_enterexit,
        TransportPref.walking => Icons.directions_walk,
      };
  String _label(TransportPref t) => switch (t) {
        TransportPref.train => 'Train',
        TransportPref.bus => 'Bus',
        TransportPref.car => 'Car',
        TransportPref.bike => 'Bike',
        TransportPref.publicTransport => 'Public transport',
        TransportPref.walking => 'Walking',
      };
}

class _SafetyPage extends StatelessWidget {
  final SafetyPreferences value;
  final ValueChanged<SafetyPreferences> onChange;
  const _SafetyPage({required this.value, required this.onChange});
  @override
  Widget build(BuildContext context) {
    Widget tile(String title, String subtitle, bool v, SafetyPreferences Function(bool) apply) {
      return SwitchListTile.adaptive(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: TextStyle(color: context.rr.textSecondary, fontSize: 12)),
        value: v,
        onChanged: (nv) => onChange(apply(nv)),
        contentPadding: EdgeInsets.zero,
        activeThumbColor: AppColors.primary,
      );
    }

    return _PageScaffold(
      title: 'Safety preferences',
      subtitle:
          'We use these as soft signals. We show risk indicators — never guarantees.',
      child: Column(
        children: [
          tile('Avoid isolated locations',
              'Prefer places that stay populated during your visit hours.',
              value.avoidIsolatedLocations,
              (v) => value.copyWith(avoidIsolatedLocations: v)),
          tile('Avoid late-night travel',
              'Arrivals & departures during daylight where possible.',
              value.avoidLateNightTravel,
              (v) => value.copyWith(avoidLateNightTravel: v)),
          tile('Prefer verified guides',
              'Guides with verified ID and reviews.',
              value.preferVerifiedGuides,
              (v) => value.copyWith(preferVerifiedGuides: v)),
          tile('Prefer women guides',
              'We\'ll bump woman-run guides in matching.',
              value.preferWomenGuides,
              (v) => value.copyWith(preferWomenGuides: v)),
          tile('Prefer populated routes',
              'Well-lit, higher-footfall route options.',
              value.preferPopulatedRoutes,
              (v) => value.copyWith(preferPopulatedRoutes: v)),
          tile('Share trip with a trusted contact',
              'You can add contacts before your trip starts.',
              value.shareTripWithContact,
              (v) => value.copyWith(shareTripWithContact: v)),
        ],
      ),
    );
  }
}
