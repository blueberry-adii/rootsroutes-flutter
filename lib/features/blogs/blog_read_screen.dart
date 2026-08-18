import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/network_image_box.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/trip_blog.dart';

/// Full-screen reader for a single blog post.
class BlogReadScreen extends StatelessWidget {
  final TripBlog blog;
  const BlogReadScreen({super.key, required this.blog});

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    final author = blog.author?.name ?? 'Traveller';
    final trip = blog.trip;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: (blog.coverImageUrl?.isNotEmpty ?? false) ? 240 : 0,
            pinned: true,
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            flexibleSpace: (blog.coverImageUrl?.isNotEmpty ?? false)
                ? FlexibleSpaceBar(
                    background: NetworkImageBox(
                      url: blog.coverImageUrl!,
                      fit: BoxFit.cover,
                      borderRadius: BorderRadius.zero,
                    ),
                  )
                : null,
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: rr.primarySoft,
                      child: Text(
                        author.isEmpty
                            ? '?'
                            : author.characters.first.toUpperCase(),
                        style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(author,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14)),
                          Text(
                            DateFormat.yMMMMd().format(blog.createdAt),
                            style:
                                TextStyle(color: rr.textMuted, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    TagChip(
                      label: '+${blog.pointsAwarded} pts',
                      icon: Icons.emoji_events_outlined,
                      background: rr.primarySoft,
                      foreground: rr.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(blog.title,
                    style: Theme.of(context).textTheme.displayMedium),
                if (trip != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.place_outlined,
                          size: 14, color: rr.textSecondary),
                      const SizedBox(width: 4),
                      Text('${trip.origin} → ${trip.destination}',
                          style: TextStyle(
                              color: rr.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  blog.body,
                  style: const TextStyle(fontSize: 15, height: 1.55),
                ),
                if (blog.photos.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('Photos',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 10),
                  ...blog.photos.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NetworkImageBox(url: p, height: 200),
                      )),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
