import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/trip_blog.dart';

final _feedProvider = FutureProvider<List<TripBlog>>((ref) {
  return ref.watch(blogsRepoProvider).feed();
});

/// Community feed of trip blogs.
class BlogsFeedScreen extends ConsumerWidget {
  const BlogsFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_feedProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Traveller stories')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(_feedProvider);
          await ref.read(_feedProvider.future);
        },
        child: async.when(
          loading: () => const NetworkLoading(label: 'Loading stories…'),
          error: (_, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              NetworkErrorRetry(
                onRetry: () => ref.invalidate(_feedProvider),
              ),
            ],
          ),
          data: (blogs) {
            if (blogs.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(32),
                children: [
                  const SizedBox(height: 60),
                  Icon(Icons.article_outlined,
                      size: 56, color: context.rr.textMuted),
                  const SizedBox(height: 12),
                  Center(
                    child: Text('No stories yet.',
                        style: TextStyle(color: context.rr.textSecondary)),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: blogs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => _BlogCard(blog: blogs[i]),
            );
          },
        ),
      ),
    );
  }
}

class _BlogCard extends StatelessWidget {
  final TripBlog blog;
  const _BlogCard({required this.blog});

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    final author = blog.author?.name ?? 'Traveller';
    final trip = blog.trip;

    return RRCard(
      padding: EdgeInsets.zero,
      onTap: () => _openReader(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (blog.coverImageUrl != null && blog.coverImageUrl!.isNotEmpty)
            NetworkImageBox(
              url: blog.coverImageUrl!,
              width: double.infinity,
              height: 160,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: rr.primarySoft,
                      child: Text(
                        author.isEmpty
                            ? '?'
                            : author.characters.first.toUpperCase(),
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                    ),
                    Text(
                      DateFormat.MMMd().format(blog.createdAt),
                      style: TextStyle(color: rr.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  blog.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 17, height: 1.2),
                ),
                const SizedBox(height: 6),
                Text(
                  blog.body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: rr.textSecondary, fontSize: 13, height: 1.35),
                ),
                if (trip != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      TagChip(
                        label: '${trip.origin} → ${trip.destination}',
                        icon: Icons.place_outlined,
                        background: rr.oceanSoft,
                        foreground: rr.ocean,
                      ),
                      TagChip(
                        label: '+${blog.pointsAwarded} pts',
                        icon: Icons.emoji_events_outlined,
                        background: rr.primarySoft,
                        foreground: rr.primary,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openReader(BuildContext context) {
    context.push(AppRoutes.blogRead, extra: blog);
  }
}
