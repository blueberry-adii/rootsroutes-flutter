import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/event_logger.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/rr_card.dart';
import '../../data/api/api_exception.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/trip.dart';

/// Post-trip composer. Traveller writes a title + story about their trip
/// and gets reward points back on submit.
class WriteBlogScreen extends ConsumerStatefulWidget {
  final Trip trip;
  const WriteBlogScreen({super.key, required this.trip});

  @override
  ConsumerState<WriteBlogScreen> createState() => _WriteBlogScreenState();
}

class _WriteBlogScreenState extends ConsumerState<WriteBlogScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _cover = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _cover.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      final res = await ref.read(blogsRepoProvider).submit(
            tripId: widget.trip.id,
            title: _title.text.trim(),
            body: _body.text.trim(),
            coverImageUrl:
                _cover.text.trim().isEmpty ? null : _cover.text.trim(),
          );
      ref.read(eventLoggerProvider).log('blog_submitted', payload: {
        'tripId': widget.trip.id,
        'points': res.pointsAwarded,
      });
      ref.read(notificationsProvider.notifier).push(
            category: AppNotificationCategory.system,
            title: '+${res.pointsAwarded} points earned',
            body:
                'Your blog "${res.blog.title}" is live. Total balance: ${res.totalPoints} pts.',
          );
      if (!mounted) return;
      await _showSuccessDialog(res.pointsAwarded, res.totalPoints);
      if (mounted) context.pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Couldn't publish — check your connection.")),
      );
    }
  }

  Future<void> _showSuccessDialog(int gained, int total) async {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        icon: Icon(Icons.emoji_events_rounded,
            color: scheme.primary, size: 40),
        title: const Text('You earned points!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('+$gained pts',
                style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 32)),
            const SizedBox(height: 6),
            Text('Total balance: $total pts',
                style: TextStyle(color: context.rr.textSecondary)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Nice'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final trip = widget.trip;
    return Scaffold(
      appBar: AppBar(title: const Text('Share your experience')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              RRCard(
                color: rr.primarySoft,
                border: Border.all(color: rr.primary),
                child: Row(
                  children: [
                    Icon(Icons.emoji_events_rounded, color: rr.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '+100 pts for a blog · +50 more with photos',
                            style: TextStyle(
                                color: rr.primary,
                                fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Redeem for future perks (booking credits, guide upgrades).',
                            style: TextStyle(
                                color: rr.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '${trip.request.origin} → ${trip.request.destination}',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: rr.textSecondary),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. "Two days chasing sunsets in Varkala"',
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.length < 3) return 'At least 3 characters';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _body,
                maxLength: 8000,
                minLines: 8,
                maxLines: 20,
                decoration: const InputDecoration(
                  labelText: 'Your story',
                  hintText:
                      'What did you see, taste, learn? Was your guide great? Any tips for future travellers?',
                  alignLabelWithHint: true,
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.length < 20) return 'Tell us at least a couple of sentences';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cover,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Cover image URL (optional)',
                  hintText: 'https://…',
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return null;
                  final uri = Uri.tryParse(s);
                  if (uri == null || !uri.hasScheme) return 'Enter a valid URL';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: _busy ? 'Publishing…' : 'Publish & collect points',
                icon: Icons.send_rounded,
                onPressed: _busy ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
