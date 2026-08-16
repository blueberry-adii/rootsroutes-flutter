import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/routing/app_router.dart';
import '../../core/services/event_logger.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/network_error_retry.dart';
import '../../core/widgets/rr_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tag_chip.dart';
import '../../data/models/message.dart';

final conversationsProvider = FutureProvider<List<Conversation>>((ref) {
  return ref.watch(messagesRepoProvider).conversations();
});

final _localsProvider =
    FutureProvider.family<List<MessageContact>, String>((ref, search) {
  return ref
      .watch(messagesRepoProvider)
      .contacts(search: search.isEmpty ? null : search, localsOnly: true);
});

/// Inbox + "find a local" screen. Tapping a conversation opens the chat;
/// tapping a local starts a new one.
class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final convosAsync = ref.watch(conversationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(conversationsProvider);
          ref.invalidate(_localsProvider(_search));
          await ref.read(conversationsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text('Talk to a local',
                style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 4),
            Text(
              'Message locals of the app to ask about a city, spot, or safety before you go.',
              style: TextStyle(color: rr.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Find a local by name or city',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Suggested locals'),
            Consumer(builder: (context, ref, _) {
              final async = ref.watch(_localsProvider(_search));
              return async.when(
                loading: () => const NetworkLoading(compact: true),
                error: (_, _) => NetworkErrorRetry(
                  compact: true,
                  onRetry: () => ref.invalidate(_localsProvider(_search)),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return RRCard(
                      child: Text(
                        'No locals available yet. Try broadening your search.',
                        style: TextStyle(color: rr.textSecondary),
                      ),
                    );
                  }
                  return SizedBox(
                    height: 132,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _LocalCard(
                        contact: list[i],
                        onTap: () => _openChat(context, ref, list[i]),
                      ),
                    ),
                  );
                },
              );
            }),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Your conversations'),
            convosAsync.when(
              loading: () => const NetworkLoading(compact: true),
              error: (_, _) => NetworkErrorRetry(
                compact: true,
                onRetry: () => ref.invalidate(conversationsProvider),
              ),
              data: (convos) {
                if (convos.isEmpty) {
                  return RRCard(
                    child: Row(
                      children: [
                        Icon(Icons.chat_bubble_outline, color: rr.textMuted),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'No conversations yet. Start one from the locals above.',
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final c in convos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ConversationTile(
                          convo: c,
                          onTap: () => context.push(
                            AppRoutes.chat,
                            extra: c,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openChat(
      BuildContext context, WidgetRef ref, MessageContact c) async {
    ref.read(eventLoggerProvider).log('chat_open_requested',
        payload: {'peerId': c.userId, 'peerRole': c.role});
    final repo = ref.read(messagesRepoProvider);
    if (!repo.live) {
      _snack(context, 'Backend offline — messaging disabled in demo mode.');
      return;
    }
    final convo = await repo.openConversation(c.userId);
    if (!context.mounted) return;
    if (convo == null) {
      _snack(context, 'Couldn\'t start conversation.');
      return;
    }
    ref.invalidate(conversationsProvider);
    context.push(AppRoutes.chat, extra: convo);
  }
}

class _LocalCard extends StatelessWidget {
  final MessageContact contact;
  final VoidCallback onTap;
  const _LocalCard({required this.contact, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 190,
      child: RRCard(
        padding: const EdgeInsets.all(12),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: context.rr.primarySoft,
                  child: Text(
                    contact.name.isEmpty
                        ? '?'
                        : contact.name.characters.first.toUpperCase(),
                    style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    contact.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
                if (contact.isVerified)
                  Icon(Icons.verified, size: 14, color: scheme.primary),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              contact.location ?? contact.role.toLowerCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: rr.textSecondary, fontSize: 12),
            ),
            const Spacer(),
            if (contact.languages.isNotEmpty)
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final l in contact.languages.take(2))
                    TagChip(
                      label: l,
                      background: rr.oceanSoft,
                      foreground: rr.ocean,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Conversation convo;
  final VoidCallback onTap;
  const _ConversationTile({required this.convo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return RRCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: context.rr.primarySoft,
            child: Text(
              convo.other.name.isEmpty
                  ? '?'
                  : convo.other.name.characters.first.toUpperCase(),
              style: TextStyle(
                  color: scheme.primary, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        convo.other.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: convo.unreadCount > 0
                              ? FontWeight.w800
                              : FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      _shortTime(convo.lastMessageAt),
                      style:
                          TextStyle(color: rr.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        convo.lastMessageBody ?? 'Say hello 👋',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: convo.unreadCount > 0
                              ? context.rr.textPrimary
                              : rr.textSecondary,
                          fontSize: 12,
                          fontWeight: convo.unreadCount > 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (convo.unreadCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${convo.unreadCount}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _shortTime(DateTime t) {
    final now = DateTime.now();
    if (now.difference(t).inHours < 24 && t.day == now.day) {
      return DateFormat.Hm().format(t);
    }
    if (now.difference(t).inDays < 7) return DateFormat.E().format(t);
    return DateFormat.MMMd().format(t);
  }
}

void _snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
