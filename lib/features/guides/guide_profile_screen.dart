import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/api/api_exception.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/guide.dart';
import '../../data/models/guide_review.dart';

/// Real reviews for a given guide id.
final _guideReviewsProvider =
    FutureProvider.family.autoDispose<List<GuideReview>, String>((ref, id) {
  return ref.watch(guidesRepoProvider).reviewsFor(id);
});

class GuideProfileScreen extends ConsumerWidget {
  final LocalGuide guide;
  const GuideProfileScreen({super.key, required this.guide});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppColors.primary,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  NetworkImageBox(
                    url: guide.photoUrl,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.zero,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.7)
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    bottom: 20,
                    right: 20,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(guide.name,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700)),
                              Text('Local guide · ${guide.location}',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                            ],
                          ),
                        ),
                        if (guide.isVerified)
                          TagChip(
                            label: 'Verified',
                            icon: Icons.verified,
                            background: Colors.white.withValues(alpha: 0.9),
                            foreground: AppColors.primary,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    _StatBox(
                      label: 'Rating',
                      value: guide.rating.toStringAsFixed(1),
                      icon: Icons.star,
                      color: context.rr.accent,
                    ),
                    _StatBox(
                      label: 'Reviews',
                      value: '${guide.reviewsCount}',
                      icon: Icons.chat_bubble_outline,
                      color: context.rr.ocean,
                    ),
                    _StatBox(
                      label: 'Experience',
                      value: '${guide.yearsExperience}y',
                      icon: Icons.timeline,
                      color: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'About'),
                RRCard(child: Text(guide.bio, style: const TextStyle(height: 1.5))),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Languages'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: guide.languages
                      .map((l) => TagChip(
                          label: l,
                          background: context.rr.oceanSoft,
                          foreground: context.rr.ocean))
                      .toList(),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Expertise'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: guide.expertise
                      .map((e) => TagChip(
                          label: e,
                          background: context.rr.rootsSoft,
                          foreground: context.rr.roots))
                      .toList(),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Pricing & availability'),
                RRCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.currency_rupee,
                              color: context.rr.textSecondary, size: 18),
                          const SizedBox(width: 8),
                          const Text('Per day',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          const Spacer(),
                          Flexible(
                            child: Text(formatInr(guide.pricePerDayInr),
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 15)),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        children: [
                          Icon(Icons.calendar_month_outlined,
                              color: context.rr.textSecondary, size: 18),
                          const SizedBox(width: 8),
                          const Text('Availability',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              guide.availableForDemoDates
                                  ? 'Available for your dates'
                                  : 'Fully booked',
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: guide.availableForDemoDates
                                    ? context.rr.safe
                                    : context.rr.risk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _GuideReviews(guideId: guide.id),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          if (guide.userId.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'This guide isn\'t on the messaging network yet.'),
                              ),
                            );
                            return;
                          }
                          final convo = await ref
                              .read(messagesRepoProvider)
                              .openConversation(guide.userId);
                          if (!context.mounted) return;
                          if (convo == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text("Couldn't start conversation — try again."),
                              ),
                            );
                            return;
                          }
                          context.push(AppRoutes.chat, extra: convo);
                        },
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Message'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: PrimaryButton(
                        label: 'Request guide',
                        icon: Icons.handshake_outlined,
                        onPressed: () async {
                          final active = ref.read(activeTripProvider);
                          final date = active?.request.startDate ??
                              DateTime.now().add(const Duration(days: 7));
                          try {
                            await ref
                                .read(guidesRepoProvider)
                                .submitRequest(
                                  guideId: guide.id,
                                  date: date,
                                  message:
                                      'Requested via Roots & Routes.',
                                  tripId: active?.id,
                                );
                            ref
                                .read(notificationsProvider.notifier)
                                .push(
                                  category: AppNotificationCategory.guide,
                                  title: 'Guide request sent',
                                  body:
                                      'Waiting for ${guide.name} to accept for ${date.day}/${date.month}.',
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Request sent to ${guide.name}.')),
                              );
                            }
                          } on ApiException catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed: ${e.message}')),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (guide.isDemo) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Note: this is a demo profile. Real guides go through KYC + community vetting.',
                    style: TextStyle(
                        color: context.rr.textMuted, fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: rr.divider),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: Theme.of(context).textTheme.bodyLarge?.color)),
            Text(label,
                style: TextStyle(
                    color: rr.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

/// Live guide reviews block. Loads from GET /guides/:id/reviews.
class _GuideReviews extends ConsumerWidget {
  final String guideId;
  const _GuideReviews({required this.guideId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rr = context.rr;
    final async = ref.watch(_guideReviewsProvider(guideId));
    return async.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          SectionHeader(title: 'Reviews'),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ],
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (reviews) {
        if (reviews.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Reviews'),
              RRCard(
                child: Row(
                  children: [
                    Icon(Icons.chat_outlined, color: rr.textMuted),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'No reviews yet — be the first after your trip.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Reviews',
              subtitle: '${reviews.length} from travellers',
            ),
            for (final r in reviews.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReviewCard(review: r),
              ),
          ],
        );
      },
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final GuideReview review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: rr.primarySoft,
                child: Text(
                  review.authorName.isEmpty
                      ? '?'
                      : review.authorName.characters.first.toUpperCase(),
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(review.authorName,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(
                DateFormat.MMMd().format(review.createdAt),
                style: TextStyle(color: rr.textMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(
                5,
                (i) => Icon(
                      i < review.rating ? Icons.star : Icons.star_border,
                      color: rr.accent,
                      size: 14,
                    )),
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(review.comment, style: const TextStyle(height: 1.4)),
          ],
        ],
      ),
    );
  }
}
