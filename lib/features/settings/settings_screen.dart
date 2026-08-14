import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/api_mode_banner.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../data/api/api_availability.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final rr = context.rr;
    final mode = ref.watch(apiModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          const SectionHeader(title: 'Appearance'),
          RRCard(
            child: RadioGroup<ThemeMode>(
              groupValue: settings.themeMode,
              onChanged: (v) => v == null ? null : ctrl.setThemeMode(v),
              child: Column(
                children: [
                  for (final option in const [
                    (ThemeMode.light, 'Light', Icons.light_mode_outlined),
                    (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
                    (
                      ThemeMode.system,
                      'System',
                      Icons.brightness_auto_outlined
                    ),
                  ])
                    RadioListTile<ThemeMode>(
                      value: option.$1,
                      contentPadding: EdgeInsets.zero,
                      title: Row(
                        children: [
                          Icon(option.$3, size: 18, color: rr.textSecondary),
                          const SizedBox(width: 10),
                          Text(option.$2,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Backend'),
          RRCard(
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('Current mode',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    const ApiModeBanner(),
                  ],
                ),
                Divider(color: rr.divider, height: 24),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Force offline demo mode',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      'Skip the /health probe and always use in-memory mocks. '
                      'Takes effect on next app launch.',
                      style: TextStyle(color: rr.textSecondary, fontSize: 12)),
                  value: settings.forceMocks,
                  onChanged: (v) async {
                    await ctrl.setForceMocks(v);
                    if (v) {
                      ref.read(apiAvailabilityProvider).markOffline();
                      ref.invalidate(apiModeProvider);
                    } else {
                      ref.read(apiModeProvider.notifier).refresh();
                    }
                  },
                ),
                Divider(color: rr.divider, height: 24),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(apiModeProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Re-check backend now'),
                ),
                const SizedBox(height: 6),
                Text(
                  mode == ApiMode.live
                      ? 'Talking to the Node backend.'
                      : 'Using in-memory demo data.',
                  style: TextStyle(color: rr.textMuted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Safety'),
          RRCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  title: const Text('Share trip with trusted contact',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      'Enables the "Share trip" action on the Safety Center.',
                      style: TextStyle(
                          color: rr.textSecondary, fontSize: 12)),
                  value: settings.tripSharingOn,
                  onChanged: ctrl.setTripSharing,
                ),
                Divider(color: rr.divider, height: 1),
                ListTile(
                  leading: const Icon(Icons.contacts_outlined),
                  title: const Text('Trusted contacts'),
                  subtitle: Text(
                      'People we notify on SOS or trip share.',
                      style: TextStyle(
                          color: rr.textSecondary, fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.trustedContacts),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'About'),
          RRCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About Roots & Routes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Roots & Routes',
                    applicationVersion: '0.1.0 · demo',
                    applicationLegalese:
                        'Hackathon prototype. Community-first, safety-aware tourism.',
                  ),
                ),
                Divider(color: rr.divider, height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Open README'),
                  subtitle: Text('See project docs / setup',
                      style: TextStyle(color: rr.textSecondary, fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
