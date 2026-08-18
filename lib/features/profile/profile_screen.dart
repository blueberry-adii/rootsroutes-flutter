import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/tourist_preferences.dart';
import '../../data/models/trip_blog.dart';

/// Reward-points balance for the signed-in user.
final _pointsProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(blogsRepoProvider).myPoints();
});

/// Blogs the current user has written.
final _myBlogsProvider = FutureProvider.autoDispose<List<TripBlog>>((ref) {
  return ref.watch(blogsRepoProvider).mine();
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final prefs = ref.watch(touristPreferencesProvider);
    final rr = context.rr;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  (user?.name.isNotEmpty ?? false)
                      ? user!.name.characters.first.toUpperCase()
                      : 'R',
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 22),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.name ?? 'Traveler',
                        style: Theme.of(context).textTheme.headlineMedium),
                    Text(user?.email ?? '',
                        style: TextStyle(color: rr.textSecondary)),
                    const SizedBox(height: 6),
                    TagChip(
                      label: user?.role.name.toUpperCase() ?? 'TRAVELER',
                      background: AppColors.primarySoft,
                      foreground: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _RewardsCard(),
          const SizedBox(height: 20),
          _MyStoriesSection(),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Your travel preferences'),
          RRCard(
            child: Column(
              children: [
                _row(context, 'Travel style', _travelLabel(prefs.travelStyle)),
                Divider(height: 20, color: rr.divider),
                _row(context, 'Interests', prefs.interests.join(', ')),
                Divider(height: 20, color: rr.divider),
                _row(context, 'Budget tier', prefs.budgetTier.name),
                Divider(height: 20, color: rr.divider),
                _row(context, 'Transport', prefs.transportPref.name),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Safety preferences'),
          RRCard(
            child: Column(
              children: [
                _safetyRow(context, 'Avoid isolated locations',
                    prefs.safety.avoidIsolatedLocations),
                _safetyRow(context, 'Avoid late-night travel',
                    prefs.safety.avoidLateNightTravel),
                _safetyRow(context, 'Prefer verified guides',
                    prefs.safety.preferVerifiedGuides),
                _safetyRow(context, 'Prefer women guides',
                    prefs.safety.preferWomenGuides),
                _safetyRow(context, 'Prefer populated routes',
                    prefs.safety.preferPopulatedRoutes),
                _safetyRow(context, 'Share trip with trusted contact',
                    prefs.safety.shareTripWithContact),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Account'),
          RRCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.settings),
                ),
                Divider(height: 1, color: rr.divider),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About Roots & Routes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Roots & Routes',
                    applicationVersion: '0.1.0',
                    applicationLegalese:
                        'Hackathon prototype. Community-first, safety-aware tourism.',
                  ),
                ),
                Divider(height: 1, color: rr.divider),
                ListTile(
                  leading: Icon(Icons.logout, color: rr.risk),
                  title: Text('Sign out', style: TextStyle(color: rr.risk)),
                  onTap: () async {
                    await ref.read(authServiceProvider).signOut();
                    if (context.mounted) context.go(AppRoutes.signIn);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final rr = context.rr;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(label, style: TextStyle(color: rr.textSecondary)),
        ),
        Expanded(
          child: Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.bodyLarge?.color)),
        ),
      ],
    );
  }

  Widget _safetyRow(BuildContext context, String label, bool on) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(on ? Icons.check_circle : Icons.circle_outlined,
              color: on ? scheme.primary : rr.textMuted, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: on
                      ? Theme.of(context).textTheme.bodyLarge?.color
                      : rr.textSecondary,
                )),
          ),
        ],
      ),
    );
  }

  String _travelLabel(TravelStyle s) => switch (s) {
        TravelStyle.solo => 'Solo',
        TravelStyle.couple => 'Couple',
        TravelStyle.family => 'Family',
        TravelStyle.friends => 'Friends',
        TravelStyle.group => 'Group',
      };
}

/// Reward-points chip. Taps into the public blogs feed.
class _RewardsCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    final async = ref.watch(_pointsProvider);
    final points = async.maybeWhen(data: (v) => v, orElse: () => 0);
    return RRCard(
      color: rr.primarySoft,
      border: Border.all(color: rr.primary),
      onTap: () => context.push(AppRoutes.blogs),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.emoji_events_rounded,
                color: scheme.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rewards',
                    style: TextStyle(
                        color: rr.textSecondary,
                        fontSize: 11,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                async.when(
                  loading: () => Text('Loading…',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          color: scheme.primary)),
                  error: (_, _) => Text('— pts',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          color: scheme.primary)),
                  data: (v) => Text('$v pts',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          color: scheme.primary)),
                ),
                Text(
                  points > 0
                      ? 'Read stories from other travellers.'
                      : 'Write a trip blog to start earning.',
                  style: TextStyle(color: rr.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: rr.textMuted),
        ],
      ),
    );
  }
}

/// List of blogs the current user has written.
class _MyStoriesSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rr = context.rr;
    final async = ref.watch(_myBlogsProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (list) {
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: 'Your stories',
              subtitle: '${list.length} published',
              onSeeAll: () => context.push(AppRoutes.blogs),
            ),
            for (final b in list.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RRCard(
                  onTap: () => context.push(AppRoutes.blogRead, extra: b),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: rr.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.article_outlined,
                            color: rr.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14)),
                            if (b.trip != null)
                              Text(
                                '${b.trip!.origin} → ${b.trip!.destination}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: rr.textSecondary, fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                      TagChip(
                        label: '+${b.pointsAwarded}',
                        icon: Icons.emoji_events_outlined,
                        background: rr.primarySoft,
                        foreground: rr.primary,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
