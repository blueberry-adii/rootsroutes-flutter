import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/notifications_controller.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/api/api_exception.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/guide.dart';
import 'guide_contact_sheet.dart';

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
                      color: AppColors.accent,
                    ),
                    _StatBox(
                      label: 'Reviews',
                      value: '${guide.reviewsCount}',
                      icon: Icons.chat_bubble_outline,
                      color: AppColors.ocean,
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
                          background: AppColors.oceanSoft,
                          foreground: AppColors.ocean))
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
                          background: AppColors.rootsSoft,
                          foreground: AppColors.roots))
                      .toList(),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Pricing & availability'),
                RRCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.currency_rupee,
                              color: AppColors.textSecondary, size: 18),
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
                          const Icon(Icons.calendar_month_outlined,
                              color: AppColors.textSecondary, size: 18),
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
                                    ? AppColors.safe
                                    : AppColors.risk,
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
                const SectionHeader(title: 'Reviews'),
                _DemoReview(
                  author: 'Meera R.',
                  stars: 5,
                  text:
                      '${guide.name} took us to places we\'d never have found on our own. Felt safe throughout.',
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            GuideContactSheet.show(context, guide),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Contact'),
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
                  const Text(
                    'Note: this is a demo profile. Real guides go through KYC + community vetting.',
                    style: TextStyle(
                        color: AppColors.textMuted, fontSize: 11),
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

class _DemoReview extends StatelessWidget {
  final String author;
  final int stars;
  final String text;
  const _DemoReview({
    required this.author,
    required this.stars,
    required this.text,
  });
  @override
  Widget build(BuildContext context) {
    return RRCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primarySoft,
                child: Text(author.characters.first,
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              Text(author,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Row(
                children: List.generate(
                    5,
                    (i) => Icon(
                          i < stars ? Icons.star : Icons.star_border,
                          color: AppColors.accent,
                          size: 14,
                        )),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }
}
