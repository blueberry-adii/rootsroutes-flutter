import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/event_logger.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/guide.dart';

class GuidesScreen extends ConsumerStatefulWidget {
  const GuidesScreen({super.key});
  @override
  ConsumerState<GuidesScreen> createState() => _GuidesScreenState();
}

/// Query params passed to the guides repo — filters live here so the
/// FutureProvider re-fetches when the user toggles a filter.
class _GuidesQuery {
  final bool womenOnly;
  const _GuidesQuery({this.womenOnly = false});

  @override
  bool operator ==(Object other) =>
      other is _GuidesQuery && other.womenOnly == womenOnly;
  @override
  int get hashCode => womenOnly.hashCode;
}

final _guidesListProvider =
    FutureProvider.family<List<LocalGuide>, _GuidesQuery>((ref, q) {
  return ref.watch(guidesRepoProvider).list(womenOnly: q.womenOnly ? true : null);
});

class _GuidesScreenState extends ConsumerState<GuidesScreen> {
  String _query = '';
  final Set<String> _selectedTags = {};
  bool? _womenOnly;

  List<LocalGuide> _filter(List<LocalGuide> all) {
    return all.where((g) {
      if (_query.isNotEmpty &&
          !g.name.toLowerCase().contains(_query.toLowerCase()) &&
          !g.expertise
              .join(' ')
              .toLowerCase()
              .contains(_query.toLowerCase())) {
        return false;
      }
      if (_selectedTags.isNotEmpty &&
          !_selectedTags.any((t) => g.expertise.contains(t))) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tags = const [
      'Beach', 'Food', 'Culture', 'Nature', 'Adventure',
      'Spirituality', 'Photography', 'History', 'Local experiences',
    ];
    // Default the women-only toggle to ON when the tourist's safety
    // preferences say so — they don't need to opt in a second time.
    final prefs = ref.watch(touristPreferencesProvider);
    final womenOnly = _womenOnly ?? prefs.safety.preferWomenGuides;
    final async = ref.watch(_guidesListProvider(_GuidesQuery(womenOnly: womenOnly)));
    final all = async.maybeWhen(data: (v) => v, orElse: () => const <LocalGuide>[]);
    final filtered = _filter(all);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text('Meet a local',
              style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 4),
          Text(
              'Verified guides who\'ve grown up in Varkala. Community-first, safety-aware.',
              style: TextStyle(color: context.rr.textSecondary)),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search guides or interests',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilterChip(
                  avatar: Icon(
                    Icons.female,
                    size: 16,
                    color: womenOnly
                        ? context.rr.primary
                        : context.rr.textSecondary,
                  ),
                  label: const Text('Women guides only'),
                  selected: womenOnly,
                  onSelected: (v) {
                    setState(() => _womenOnly = v);
                    ref
                        .read(eventLoggerProvider)
                        .log('guides_women_only_toggled', payload: {'value': v});
                  },
                  selectedColor: context.rr.primarySoft,
                  labelStyle: TextStyle(
                    color: womenOnly
                        ? context.rr.primary
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              if (prefs.safety.preferWomenGuides) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: 'On by default — your safety preferences.',
                  child: Icon(Icons.info_outline,
                      size: 16, color: context.rr.textMuted),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tags.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final t = tags[i];
                final sel = _selectedTags.contains(t);
                return FilterChip(
                  label: Text(t),
                  selected: sel,
                  onSelected: (v) => setState(() {
                    v ? _selectedTags.add(t) : _selectedTags.remove(t);
                  }),
                  selectedColor: context.rr.primarySoft,
                  labelStyle: TextStyle(
                    color: sel
                        ? context.rr.primary
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
              title: async.when(
            loading: () => 'Loading guides…',
            error: (_, _) => 'Guides unavailable',
            data: (_) => '${filtered.length} guides available',
          )),
          async.when(
            loading: () => const NetworkLoading(),
            error: (_, _) => NetworkErrorRetry(
              onRetry: () => ref.invalidate(
                  _guidesListProvider(_GuidesQuery(womenOnly: womenOnly))),
            ),
            data: (_) => Column(
              children: [
                for (final g in filtered)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _GuideTile(
                      guide: g,
                      onTap: () {
                        ref.read(eventLoggerProvider).log('guide_viewed',
                            payload: {'id': g.id, 'name': g.name});
                        context.push(AppRoutes.guideDetail, extra: g);
                      },
                    ),
                  ),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No guides match those filters.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.rr.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideTile extends StatelessWidget {
  final LocalGuide guide;
  final VoidCallback onTap;
  const _GuideTile({required this.guide, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rr = context.rr;
    return RRCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NetworkImageBox(
                url: guide.photoUrl,
                width: 60,
                height: 60,
                borderRadius: BorderRadius.circular(999),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(guide.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16)),
                        ),
                        if (guide.isVerified) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.verified,
                              color: scheme.primary, size: 16),
                        ],
                      ],
                    ),
                    Text('Guide · ${guide.location}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: rr.textSecondary, fontSize: 12)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.star,
                            color: scheme.secondary, size: 14),
                        const SizedBox(width: 4),
                        Text(guide.rating.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(width: 4),
                        Text('(${guide.reviewsCount})',
                            style: TextStyle(
                                fontSize: 11, color: rr.textMuted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${formatInr(guide.pricePerDayInr)}/day',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  if (guide.isDemo) ...[
                    const SizedBox(height: 4),
                    Text('Demo',
                        style: TextStyle(
                            fontSize: 10, color: rr.textMuted)),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final lang in guide.languages.take(3))
                TagChip(
                  label: lang,
                  background: rr.oceanSoft,
                  foreground: rr.ocean,
                ),
              for (final e in guide.expertise.take(3))
                TagChip(
                  label: e,
                  background: rr.rootsSoft,
                  foreground: rr.roots,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
