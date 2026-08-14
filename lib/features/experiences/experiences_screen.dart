import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/save_button.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/mock/mock_experiences.dart';
import '../../data/models/experience.dart';
import '../../data/models/saved_place.dart';

class ExperiencesScreen extends StatefulWidget {
  const ExperiencesScreen({super.key});
  @override
  State<ExperiencesScreen> createState() => _ExperiencesScreenState();
}

class _ExperiencesScreenState extends State<ExperiencesScreen> {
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
  ];

  List<LocalExperience> get _filtered => _selectedCategory == 'All'
      ? MockExperiences.all
      : MockExperiences.all
          .where((e) => e.category == _selectedCategory)
          .toList();

  @override
  Widget build(BuildContext context) {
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
                    onSelected: (_) => setState(() => _selectedCategory = c),
                    selectedColor: AppColors.primarySoft,
                    labelStyle: TextStyle(
                        color:
                            sel ? AppColors.primary : AppColors.textPrimary,
                        fontWeight: FontWeight.w600),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: _filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _ExperienceCard(exp: _filtered[i]),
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
                  background: Colors.white.withValues(alpha: 0.92),
                  foreground: AppColors.textPrimary,
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: TagChip(
                  label: 'Roots ${exp.rootsScore}',
                  background: AppColors.rootsSoft,
                  foreground: AppColors.roots,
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
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 10),
                Text(exp.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.35)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.timer_outlined,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${exp.duration.inHours}h ${(exp.duration.inMinutes % 60).toString().padLeft(2, '0')}m',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 14),
                    const Icon(Icons.star,
                        size: 14, color: AppColors.accent),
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
                  color: AppColors.divider,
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
                style: const TextStyle(color: AppColors.textSecondary)),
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
                  background: AppColors.rootsSoft,
                  foreground: AppColors.roots,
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
