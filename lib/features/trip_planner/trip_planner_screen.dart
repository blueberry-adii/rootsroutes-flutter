import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/rr_card.dart';
import '../../data/models/tourist_preferences.dart';
import '../../data/models/trip.dart';
import 'trip_generating_screen.dart';

class TripPlannerScreen extends ConsumerStatefulWidget {
  const TripPlannerScreen({super.key});
  @override
  ConsumerState<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends ConsumerState<TripPlannerScreen> {
  final _controller = PageController();
  int _step = 0;
  final _totalSteps = 7;

  // Trip inputs
  String _origin = 'Bangalore';
  String _destination = 'Varkala';
  DateTime _startDate = DateTime.now().add(const Duration(days: 14));
  DateTime _endDate = DateTime.now().add(const Duration(days: 16));
  int _travellers = 1;
  TravelStyle _style = TravelStyle.solo;
  final Set<String> _interests = {'Beaches', 'Food', 'Culture'};
  int _budget = 8000;
  TransportPref _transport = TransportPref.train;
  String _routePref = 'balanced';
  SafetyPreferences _safety = const SafetyPreferences(
    avoidIsolatedLocations: true,
    avoidLateNightTravel: true,
    preferVerifiedGuides: true,
    preferWomenGuides: true,
  );

  @override
  void initState() {
    super.initState();
    final saved = ref.read(touristPreferencesProvider);
    _style = saved.travelStyle;
    _interests
      ..clear()
      ..addAll(saved.interests);
    _transport = saved.transportPref;
    _safety = saved.safety;
  }

  void _next() {
    if (_step < _totalSteps - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    } else {
      _submit();
    }
  }

  void _back() {
    if (_step == 0) {
      context.pop();
    } else {
      _controller.previousPage(
          duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  Future<void> _submit() async {
    final request = TripRequest(
      origin: _origin,
      destination: _destination,
      startDate: _startDate,
      endDate: _endDate,
      travellers: _travellers,
      travelStyle: _style,
      interests: _interests.toList(),
      budgetInr: _budget,
      transport: _transport,
      routePreference: _routePref,
      safety: _safety,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TripGeneratingScreen(request: request)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: _back, icon: const Icon(Icons.arrow_back)),
        title: Text('Step ${_step + 1} of $_totalSteps'),
      ),
      body: Column(
        children: [
          _ProgressBar(current: _step, total: _totalSteps),
          Expanded(
            child: PageView(
              controller: _controller,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (i) => setState(() => _step = i),
              children: [
                _WhereStep(
                  origin: _origin,
                  destination: _destination,
                  onOrigin: (v) => setState(() => _origin = v),
                  onDest: (v) => setState(() => _destination = v),
                ),
                _WhenStep(
                  start: _startDate,
                  end: _endDate,
                  onChange: (s, e) => setState(() {
                    _startDate = s;
                    _endDate = e;
                  }),
                ),
                _WithStep(
                  style: _style,
                  travellers: _travellers,
                  onStyle: (v) => setState(() => _style = v),
                  onTravellers: (v) => setState(() => _travellers = v),
                ),
                _InterestsStep(
                  values: _interests,
                  onChange: (v) => setState(() {
                    _interests
                      ..clear()
                      ..addAll(v);
                  }),
                ),
                _BudgetStep(
                  value: _budget,
                  onChange: (v) => setState(() => _budget = v),
                ),
                _TransportStep(
                  transport: _transport,
                  routePref: _routePref,
                  onTransport: (v) => setState(() => _transport = v),
                  onRoutePref: (v) => setState(() => _routePref = v),
                ),
                _SafetyStep(
                  value: _safety,
                  onChange: (v) => setState(() => _safety = v),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: PrimaryButton(
              label: _step == _totalSteps - 1 ? 'Generate my trip' : 'Continue',
              icon: _step == _totalSteps - 1 ? Icons.auto_awesome : null,
              onPressed: _next,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final int current;
  final int total;
  const _ProgressBar({required this.current, required this.total});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: LinearProgressIndicator(
        value: (current + 1) / total,
        minHeight: 6,
        color: AppColors.primary,
        backgroundColor: AppColors.divider,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _StepScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const _StepScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _WhereStep extends StatelessWidget {
  final String origin;
  final String destination;
  final ValueChanged<String> onOrigin;
  final ValueChanged<String> onDest;
  const _WhereStep({
    required this.origin,
    required this.destination,
    required this.onOrigin,
    required this.onDest,
  });
  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Where are you going?',
      subtitle: 'Only Bangalore → Varkala is fully wired for the demo.',
      child: Column(
        children: [
          TextFormField(
            initialValue: origin,
            decoration: const InputDecoration(
              labelText: 'From',
              prefixIcon: Icon(Icons.trip_origin),
            ),
            onChanged: onOrigin,
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: destination,
            decoration: const InputDecoration(
              labelText: 'To',
              prefixIcon: Icon(Icons.place_outlined),
            ),
            onChanged: onDest,
          ),
        ],
      ),
    );
  }
}

class _WhenStep extends StatefulWidget {
  final DateTime start;
  final DateTime end;
  final void Function(DateTime, DateTime) onChange;
  const _WhenStep(
      {required this.start, required this.end, required this.onChange});
  @override
  State<_WhenStep> createState() => _WhenStepState();
}

class _WhenStepState extends State<_WhenStep> {
  Future<void> _pick() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: widget.start, end: widget.end),
    );
    if (range != null) widget.onChange(range.start, range.end);
  }

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'When?',
      subtitle: 'Pick your travel window.',
      child: RRCard(
        onTap: _pick,
        child: Row(
          children: [
            const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Travel dates',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                  Text(
                    formatDateRange(widget.start, widget.end),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ],
              ),
            ),
            const Icon(Icons.edit_calendar_outlined,
                color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _WithStep extends StatelessWidget {
  final TravelStyle style;
  final int travellers;
  final ValueChanged<TravelStyle> onStyle;
  final ValueChanged<int> onTravellers;
  const _WithStep({
    required this.style,
    required this.travellers,
    required this.onStyle,
    required this.onTravellers,
  });
  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Who\'s coming?',
      subtitle: 'Helps us tune pace and stays.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: TravelStyle.values.map((s) {
              final sel = s == style;
              return ChoiceChip(
                selected: sel,
                onSelected: (_) => onStyle(s),
                label: Text(_label(s)),
                selectedColor: AppColors.primarySoft,
                labelStyle: TextStyle(
                  color: sel ? AppColors.primary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text('Travellers',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: travellers > 1 ? () => onTravellers(travellers - 1) : null,
                icon: const Icon(Icons.remove),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text('$travellers',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 18)),
              ),
              IconButton.filledTonal(
                onPressed: () => onTravellers(travellers + 1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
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

class _InterestsStep extends StatelessWidget {
  final Set<String> values;
  final ValueChanged<Set<String>> onChange;
  const _InterestsStep({required this.values, required this.onChange});
  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'What do you enjoy?',
      subtitle: 'Pick a few. We\'ll shape the itinerary around these.',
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
            selectedColor: AppColors.primarySoft,
            labelStyle: TextStyle(
              color: selected ? AppColors.primary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BudgetStep extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChange;
  const _BudgetStep({required this.value, required this.onChange});
  @override
  State<_BudgetStep> createState() => _BudgetStepState();
}

class _BudgetStepState extends State<_BudgetStep> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value.toString());
  }

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Budget',
      subtitle: 'Total for the whole trip (₹).',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Total budget',
              prefixText: '₹ ',
            ),
            onChanged: (v) =>
                widget.onChange(int.tryParse(v.replaceAll(',', '')) ?? 0),
          ),
          const SizedBox(height: 16),
          Slider(
            value: widget.value.toDouble().clamp(1000, 100000),
            min: 1000,
            max: 100000,
            divisions: 99,
            label: formatInr(widget.value),
            onChanged: (v) {
              _controller.text = v.round().toString();
              widget.onChange(v.round());
            },
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _quickBudget(5000),
              _quickBudget(8000),
              _quickBudget(15000),
              _quickBudget(30000),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickBudget(int amount) {
    return ChoiceChip(
      label: Text(formatInr(amount)),
      selected: widget.value == amount,
      onSelected: (_) {
        _controller.text = amount.toString();
        widget.onChange(amount);
      },
      selectedColor: AppColors.primarySoft,
      labelStyle: TextStyle(
        color: widget.value == amount
            ? AppColors.primary
            : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _TransportStep extends StatelessWidget {
  final TransportPref transport;
  final String routePref;
  final ValueChanged<TransportPref> onTransport;
  final ValueChanged<String> onRoutePref;
  const _TransportStep({
    required this.transport,
    required this.routePref,
    required this.onTransport,
    required this.onRoutePref,
  });
  @override
  Widget build(BuildContext context) {
    final routePrefs = const [
      ('fastest', 'Fastest', Icons.bolt),
      ('cheapest', 'Cheapest', Icons.currency_rupee),
      ('scenic', 'Scenic', Icons.landscape),
      ('balanced', 'Balanced', Icons.balance),
      ('safety-focused', 'Safety-focused', Icons.shield),
    ];
    return _StepScaffold(
      title: 'How do you want to travel?',
      subtitle: 'Pick a preferred mode and route style.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mode',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: TransportPref.values.map((t) {
              final sel = t == transport;
              return ChoiceChip(
                selected: sel,
                onSelected: (_) => onTransport(t),
                avatar: Icon(_icon(t),
                    size: 16,
                    color: sel
                        ? AppColors.primary
                        : AppColors.textSecondary),
                label: Text(_label(t)),
                selectedColor: AppColors.primarySoft,
                labelStyle: TextStyle(
                  color: sel ? AppColors.primary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          const Text('Route style',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: routePrefs.map((r) {
              final sel = r.$1 == routePref;
              return ChoiceChip(
                selected: sel,
                onSelected: (_) => onRoutePref(r.$1),
                avatar: Icon(r.$3,
                    size: 16,
                    color: sel
                        ? AppColors.primary
                        : AppColors.textSecondary),
                label: Text(r.$2),
                selectedColor: AppColors.primarySoft,
                labelStyle: TextStyle(
                  color: sel ? AppColors.primary : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
        ],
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

class _SafetyStep extends StatelessWidget {
  final SafetyPreferences value;
  final ValueChanged<SafetyPreferences> onChange;
  const _SafetyStep({required this.value, required this.onChange});
  @override
  Widget build(BuildContext context) {
    Widget tile(String title, bool v, SafetyPreferences Function(bool) apply) {
      return SwitchListTile.adaptive(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        value: v,
        onChanged: (nv) => onChange(apply(nv)),
        contentPadding: EdgeInsets.zero,
        activeThumbColor: AppColors.primary,
      );
    }

    return _StepScaffold(
      title: 'Safety preferences',
      subtitle: 'Soft signals. We show risk indicators, not guarantees.',
      child: Column(
        children: [
          tile('Avoid isolated locations', value.avoidIsolatedLocations,
              (v) => value.copyWith(avoidIsolatedLocations: v)),
          tile('Avoid late-night travel', value.avoidLateNightTravel,
              (v) => value.copyWith(avoidLateNightTravel: v)),
          tile('Prefer verified guides', value.preferVerifiedGuides,
              (v) => value.copyWith(preferVerifiedGuides: v)),
          tile('Prefer women guides', value.preferWomenGuides,
              (v) => value.copyWith(preferWomenGuides: v)),
          tile('Prefer populated routes', value.preferPopulatedRoutes,
              (v) => value.copyWith(preferPopulatedRoutes: v)),
          tile('Share trip with a trusted contact',
              value.shareTripWithContact,
              (v) => value.copyWith(shareTripWithContact: v)),
        ],
      ),
    );
  }
}
