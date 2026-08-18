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
import '../../data/models/experience.dart';
import '../../data/models/saved_place.dart';

/// Live-backed experiences list. The backend guarantees a non-empty
/// response (mock corpus fills in when the DB is bare), so this screen
/// always renders content.
final _experiencesListProvider =
    FutureProvider.family<List<LocalExperience>, String?>((ref, category) {
  return ref.watch(experiencesRepoProvider).list(category: category);
});

class ExperiencesScreen extends ConsumerStatefulWidget {
  const ExperiencesScreen({super.key});
  @override
  ConsumerState<ExperiencesScreen> createState() => _ExperiencesScreenState();
}

class _ExperiencesScreenState extends ConsumerState<ExperiencesScreen> {
  String _selectedCategory = 'All';

  static const _categories = [
    'All',
    'Local Food',
    'Village Walk',
    'Fishing Experience',
    'Cultural Experience',
    'Photography',
    'Local Markets',
    'Traditional Activities',
    'Nature Experiences',
    'Adventure Sports',
    'Wellness',
    'Culture',
    'Heritage',
    'Performing Arts',
    'Food',
    'Adventure',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(eventLoggerProvider).log('experiences_opened');
    });
  }

  @override
  Widget build(BuildContext context) {
    final category = _selectedCategory == 'All' ? null : _selectedCategory;
    final async = ref.watch(_experiencesListProvider(category));

    return Scaffold(
      appBar: AppBar(title: const Text('Experience Varkala like a local')),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final c = _categories[i];
                final sel = c == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: sel,
                    onSelected: (_) {
                      setState(() => _selectedCategory = c);
                      ref
                          .read(eventLoggerProvider)
                          .log('experiences_filter', payload: {'category': c});
                    },
                    selectedColor: context.rr.primarySoft,
                    labelStyle: TextStyle(
                        color: sel
                            ? context.rr.primary
                            : Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const NetworkLoading(),
              error: (_, _) => NetworkErrorRetry(
                onRetry: () =>
                    ref.invalidate(_experiencesListProvider(category)),
              ),
              data: (all) {
                if (all.isEmpty) {
                  return const Center(child: Text('No experiences yet.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: all.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _ExperienceCard(exp: all[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExperienceCard extends StatelessWidget {
  final LocalExperience exp;
  const _ExperienceCard({required this.exp});

  void _open(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExperienceSheet(exp: exp),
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
                url: exp.imageUrl,
                height: 170,
                width: double.infinity,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: TagChip(
                  label: exp.category,
                  // Pill bg is fixed white — pin foreground dark so it reads
                  // on both themes.
                  background: Colors.white.withValues(alpha: 0.92),
                  foreground: AppColors.textPrimary,
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: TagChip(
                  label: 'Roots ${exp.rootsScore}',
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
                Text(exp.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 2),
                Text('by ${exp.provider}',
                    style: TextStyle(
                        color: context.rr.textSecondary, fontSize: 12)),
                const SizedBox(height: 10),
                Text(exp.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.35)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 14, color: context.rr.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${exp.duration.inHours}h ${(exp.duration.inMinutes % 60).toString().padLeft(2, '0')}m',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 14),
                    Icon(Icons.star,
                        size: 14, color: context.rr.accent),
                    const SizedBox(width: 4),
                    Text(exp.rating.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(exp.priceInr == 0
                            ? 'Free'
                            : formatInr(exp.priceInr),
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
}

class _ExperienceSheet extends StatelessWidget {
  final LocalExperience exp;
  const _ExperienceSheet({required this.exp});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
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
            NetworkImageBox(url: exp.imageUrl, height: 200),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(exp.name,
                      style: Theme.of(context).textTheme.headlineMedium),
                ),
                SaveButton(
                  kind: SavedTargetKind.experience,
                  targetId: exp.id,
                  name: exp.name,
                  imageUrl: exp.imageUrl,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('by ${exp.provider}',
                style: TextStyle(color: context.rr.textSecondary)),
            const SizedBox(height: 12),
            Row(
              children: [
                TagChip(label: exp.category),
                const SizedBox(width: 6),
                TagChip(
                    label: '${exp.duration.inMinutes ~/ 60}h '
                        '${(exp.duration.inMinutes % 60).toString().padLeft(2, '0')}m',
                    icon: Icons.timer_outlined),
                const SizedBox(width: 6),
                TagChip(
                  label: 'Roots ${exp.rootsScore}',
                  background: context.rr.rootsSoft,
                  foreground: context.rr.roots,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(exp.description,
                style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    exp.priceInr == 0 ? 'Free' : formatInr(exp.priceInr),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'Contact ${exp.provider} via a matched guide (demo).')),
                    );
                  },
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
