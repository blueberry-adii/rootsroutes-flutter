import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/save_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/destination.dart';
import '../../data/models/saved_place.dart';

/// Fetches the places-of-interest attached to a given destination.
final _placesProvider =
    FutureProvider.family<List<PlaceOfInterest>, String>((ref, id) {
  return ref.watch(destinationsRepoProvider).placesFor(id);
});

class DestinationDetailScreen extends ConsumerWidget {
  final Destination destination;
  const DestinationDetailScreen({super.key, required this.destination});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    final places = ref.watch(_placesProvider(destination.id));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: scheme.primary,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              SaveButton(
                kind: SavedTargetKind.destination,
                targetId: destination.id,
                name: destination.name,
                imageUrl: destination.imageUrl,
                filledColor: Colors.white,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(56, 0, 16, 14),
              title: Text(
                destination.name,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 20),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  NetworkImageBox(
                    url: destination.imageUrl,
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
                          Colors.black.withValues(alpha: 0.7),
                        ],
                      ),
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
                if (destination.region.isNotEmpty)
                  Text(destination.region,
                      style: TextStyle(color: rr.textSecondary)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.star, size: 16, color: scheme.secondary),
                    const SizedBox(width: 4),
                    Text(destination.rating.toStringAsFixed(1),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(width: 12),
                    TagChip(
                      label: 'Roots ${destination.rootsScore}',
                      background: rr.rootsSoft,
                      foreground: rr.roots,
                    ),
                    const SizedBox(width: 6),
                    TagChip(
                      label: 'Safety ${destination.safetyScore}',
                      background: rr.safe.withValues(alpha: 0.12),
                      foreground: rr.safe,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: destination.categories
                      .map((c) => TagChip(label: c))
                      .toList(),
                ),
                const SizedBox(height: 20),
                RRCard(
                  child: Text(destination.description,
                      style: const TextStyle(height: 1.5)),
                ),
                const SizedBox(height: 24),
                SectionHeader(
                  title: 'Places to visit',
                  subtitle: places.maybeWhen(
                      data: (v) => '${v.length} handpicked',
                      orElse: () => null),
                ),
                places.when(
                  loading: () => const NetworkLoading(compact: true),
                  error: (_, _) => NetworkErrorRetry(
                    compact: true,
                    onRetry: () =>
                        ref.invalidate(_placesProvider(destination.id)),
                  ),
                  data: (list) {
                    if (list.isEmpty) {
                      return Text('No places listed yet.',
                          style: TextStyle(color: rr.textMuted));
                    }
                    return Column(
                      children: list
                          .map((p) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _PlaceTile(place: p),
                              ))
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push(AppRoutes.experiences),
                        icon: const Icon(Icons.local_activity_outlined),
                        label: const Text('Experiences'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push(AppRoutes.stays),
                        icon: const Icon(Icons.hotel_outlined),
                        label: const Text('Stays'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Plan a trip here',
                  icon: Icons.auto_awesome,
                  onPressed: () => context.push(AppRoutes.planner),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  final PlaceOfInterest place;
  const _PlaceTile({required this.place});
  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NetworkImageBox(
            url: place.imageUrl,
            width: 72,
            height: 72,
            borderRadius: BorderRadius.circular(14),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text('${place.category} · ${place.bestTime}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: rr.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.star, size: 12, color: scheme.secondary),
                    const SizedBox(width: 3),
                    Text(place.rating.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 10),
                    Icon(Icons.timer_outlined, size: 12, color: rr.textMuted),
                    const SizedBox(width: 3),
                    Text(
                      '${place.visitDuration.inMinutes ~/ 60}h '
                      '${(place.visitDuration.inMinutes % 60).toString().padLeft(2, '0')}m',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Spacer(),
                    Text(
                      place.approxCostInr == 0
                          ? 'Free'
                          : formatInr(place.approxCostInr),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
