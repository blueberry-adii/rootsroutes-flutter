import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/rr_card.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/trip.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  final Trip trip;
  const ReviewScreen({super.key, required this.trip});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  int _route = 5, _guide = 5, _places = 5, _safety = 5, _cost = 4;
  final _text = TextEditingController();
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    // Backend now accepts a multi-dimensional `ratings` object and computes
    // the average server-side (Backend.md §4.1). Comment must be at least
    // 5 chars per the schema, so we fall back to a summary if the user
    // didn't type anything.
    final guideMatch = widget.trip.itinerary.recommendedGuide;
    final text = _text.text.trim();
    final comment = text.isNotEmpty
        ? text
        : (guideMatch != null
            ? 'Route $_route★ · Guide $_guide★ · Places $_places★ · Safety $_safety★ · Cost $_cost★.'
            : 'Route $_route★ · Places $_places★ · Safety $_safety★ · Cost $_cost★.');

    final ok = await ref.read(tripsApiRepoProvider).postReview(
          tripId: widget.trip.id,
          guideId: guideMatch?.guide.id,
          ratings: {
            'route': _route,
            if (guideMatch != null) 'guide': _guide,
            'places': _places,
            'safety': _safety,
            'costAccuracy': _cost,
          },
          comment: comment,
        );

    ref.read(notificationsProvider.notifier).push(
          category: AppNotificationCategory.trip,
          title: ok ? 'Review submitted' : 'Review not saved',
          body: ok
              ? 'Thanks — your feedback improves recommendations for other travellers.'
              : "We couldn't reach the server. Try again shortly.",
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Feedback saved. Thank you!'
            : "Couldn't save review. Check your connection."),
      ),
    );
    setState(() => _submitting = false);
    if (!ok) return; // don't push the user forward when the save failed
    // Offer to write a blog next — awards points on submit.
    await _promptForBlog();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  Future<void> _promptForBlog() async {
    if (!mounted) return;
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    final wants = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        icon: Icon(Icons.emoji_events_rounded,
            color: scheme.primary, size: 36),
        title: const Text('Earn +100 points'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Share your story about this trip and get reward points.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text('+50 bonus if you add photos.',
                style: TextStyle(color: rr.textSecondary, fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Maybe later'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Write my story'),
          ),
        ],
      ),
    );
    if (wants == true && mounted) {
      await context.push(AppRoutes.writeBlog, extra: widget.trip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final hasGuide = widget.trip.itinerary.recommendedGuide != null;
    return Scaffold(
      appBar: AppBar(title: const Text('How was your trip?')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text('Your ${widget.trip.request.destination} journey',
              style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 4),
          Text('Your feedback trains better recommendations.',
              style: TextStyle(color: rr.textSecondary)),
          const SizedBox(height: 20),
          _StarRow(
              label: 'Route',
              value: _route,
              onChanged: (v) => setState(() => _route = v)),
          if (hasGuide)
            _StarRow(
                label: 'Guide',
                value: _guide,
                onChanged: (v) => setState(() => _guide = v)),
          _StarRow(
              label: 'Places',
              value: _places,
              onChanged: (v) => setState(() => _places = v)),
          _StarRow(
              label: 'Safety experience',
              value: _safety,
              onChanged: (v) => setState(() => _safety = v)),
          _StarRow(
              label: 'Cost accuracy',
              value: _cost,
              onChanged: (v) => setState(() => _cost = v)),
          const SizedBox(height: 12),
          RRCard(
            child: TextField(
              controller: _text,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Tell us more (optional, min 5 characters)',
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Submit feedback',
            icon: Icons.check,
            loading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  const _StarRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 15)),
          ),
          Row(
            children: List.generate(
              5,
              (i) => IconButton(
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () => onChanged(i + 1),
                icon: Icon(
                  i < value ? Icons.star : Icons.star_border,
                  color: scheme.secondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
