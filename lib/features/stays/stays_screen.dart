import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/event_logger.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/save_button.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/accommodation.dart';
import '../../core/utils/launchers.dart';
import '../../data/models/saved_place.dart';

final _staysListProvider = FutureProvider<List<Accommodation>>((ref) {
  return ref.watch(staysRepoProvider).list();
});

class StaysScreen extends ConsumerStatefulWidget {
  const StaysScreen({super.key});
  @override
  ConsumerState<StaysScreen> createState() => _StaysScreenState();
}

class _StaysScreenState extends ConsumerState<StaysScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(eventLoggerProvider).log('stays_opened');
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_staysListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Stays in Varkala')),
      body: async.when(
        loading: () => const NetworkLoading(label: 'Fetching stays…'),
        error: (_, _) => NetworkErrorRetry(
          onRetry: () => ref.invalidate(_staysListProvider),
        ),
        data: (stays) {
          if (stays.isEmpty) {
            return const Center(child: Text('No stays yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: stays.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _StayCard(stay: stays[i]),
          );
        },
      ),
    );
  }
}

class _StayCard extends StatelessWidget {
  final Accommodation stay;
  const _StayCard({required this.stay});

  void _open(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StaySheet(stay: stay),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RRCard(
      padding: EdgeInsets.zero,
      onTap: () => _open(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              NetworkImageBox(
                url: stay.imageUrl,
                height: 170,
                width: double.infinity,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: TagChip(
                  label: _label(stay.type),
                  // Pill bg is fixed white — pin foreground dark.
                  background: Colors.white.withValues(alpha: 0.92),
                  foreground: AppColors.textPrimary,
                ),
              ),
              if (stay.isCommunity)
                Positioned(
                  right: 12,
                  top: 12,
                  child: TagChip(
                    label: 'Community',
                    icon: Icons.diversity_3,
                    background: context.rr.rootsSoft,
                    foreground: context.rr.roots,
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(stay.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                    if (stay.isVerified)
                      const Icon(Icons.verified,
                          color: AppColors.primary, size: 18),
                  ],
                ),
                Text(stay.location,
                    style: TextStyle(
                        color: context.rr.textSecondary, fontSize: 12)),
                const SizedBox(height: 8),
                Text(stay.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.35)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: stay.amenities
                      .take(4)
                      .map((a) => TagChip(label: a))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.star,
                        color: context.rr.accent, size: 14),
                    const SizedBox(width: 4),
                    Text(stay.rating.toStringAsFixed(1),
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12)),
                    const Spacer(),
                    Text('${formatInr(stay.pricePerNightInr)}/night',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _label(StayType t) => switch (t) {
        StayType.homestay => 'Homestay',
        StayType.boutique => 'Boutique',
        StayType.resort => 'Resort',
        StayType.hostel => 'Hostel',
      };
}

class _StaySheet extends StatelessWidget {
  final Accommodation stay;
  const _StaySheet({required this.stay});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scroll) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.rr.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            NetworkImageBox(url: stay.imageUrl, height: 200),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(stay.name,
                      style: Theme.of(context).textTheme.headlineMedium),
                ),
                if (stay.isVerified)
                  const Icon(Icons.verified,
                      color: AppColors.primary, size: 22),
                SaveButton(
                  kind: SavedTargetKind.accommodation,
                  targetId: stay.id,
                  name: stay.name,
                  imageUrl: stay.imageUrl,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(stay.location,
                style: TextStyle(color: context.rr.textSecondary)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in stay.amenities) TagChip(label: a),
                if (stay.isCommunity)
                  TagChip(
                    label: 'Community stay',
                    icon: Icons.diversity_3,
                    background: context.rr.rootsSoft,
                    foreground: context.rr.roots,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(stay.description, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${formatInr(stay.pricePerNightInr)}/night',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 18)),
                      Row(
                        children: [
                          Icon(Icons.star,
                              size: 14, color: context.rr.accent),
                          const SizedBox(width: 4),
                          Text(stay.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    await Launchers.copy('${stay.name} — ${stay.location}');
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Address copied — paste into Maps to navigate.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_all_outlined),
                  label: const Text('Copy address'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
