import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/tourist_preferences.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final prefs = ref.watch(touristPreferencesProvider);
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
                        style: const TextStyle(color: AppColors.textSecondary)),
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
          const SectionHeader(title: 'Your travel preferences'),
          RRCard(
            child: Column(
              children: [
                _row('Travel style', _travelLabel(prefs.travelStyle)),
                const Divider(height: 20),
                _row('Interests', prefs.interests.join(', ')),
                const Divider(height: 20),
                _row('Budget tier', prefs.budgetTier.name),
                const Divider(height: 20),
                _row('Transport', prefs.transportPref.name),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Safety preferences'),
          RRCard(
            child: Column(
              children: [
                _safetyRow('Avoid isolated locations',
                    prefs.safety.avoidIsolatedLocations),
                _safetyRow('Avoid late-night travel',
                    prefs.safety.avoidLateNightTravel),
                _safetyRow('Prefer verified guides',
                    prefs.safety.preferVerifiedGuides),
                _safetyRow('Prefer women guides',
                    prefs.safety.preferWomenGuides),
                _safetyRow('Prefer populated routes',
                    prefs.safety.preferPopulatedRoutes),
                _safetyRow('Share trip with trusted contact',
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
                const Divider(height: 1),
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
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.logout, color: AppColors.risk),
                  title: const Text('Sign out',
                      style: TextStyle(color: AppColors.risk)),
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

  Widget _row(String label, String value) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 120,
              child: Text(label,
                  style: const TextStyle(color: AppColors.textSecondary))),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      );

  Widget _safetyRow(String label, bool on) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(on ? Icons.check_circle : Icons.circle_outlined,
                color: on ? AppColors.primary : AppColors.textMuted, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      );

  String _travelLabel(TravelStyle s) => switch (s) {
        TravelStyle.solo => 'Solo',
        TravelStyle.couple => 'Couple',
        TravelStyle.family => 'Family',
        TravelStyle.friends => 'Friends',
        TravelStyle.group => 'Group',
      };
}
