import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/message.dart';

/// `GET/POST /messages/...` — direct peer-to-peer texts.
///
/// Falls back to empty lists / no-ops when offline; the chat UI shows an
/// empty state banner in that case.
class MessagesRepository {
  final ApiClient? api;
  final bool live;

  const MessagesRepository({this.api, this.live = false});

  /// List all app users the signed-in user can text.
  /// [localsOnly] filters to guides / users with a guide profile.
  Future<List<MessageContact>> contacts({
    String? search,
    String? city,
    bool localsOnly = false,
  }) async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/messages/contacts', query: {
        'search': ?search,
        'city': ?city,
        'localsOnly': ?localsOnly ? 'true' : null,
      });
      return safeParseList(r.data, MessageContact.fromMap, tag: 'contacts');
    } catch (_) {
      return const [];
    }
  }

  Future<List<Conversation>> conversations() async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList('/messages/conversations');
      return safeParseList(r.data, Conversation.fromMap, tag: 'conversations');
    } catch (_) {
      return const [];
    }
  }

  /// Open (or create) a 1:1 conversation with [otherUserId].
  /// Returns null when offline or on failure.
  Future<Conversation?> openConversation(String otherUserId) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post('/messages/conversations',
          body: {'otherUserId': otherUserId});
      if (data is! Map<String, dynamic>) return null;
      // Backend returns the conversation shell without lastMessage/unreadCount;
      // pad it out to keep the model happy.
      return Conversation.fromMap({
        ...data,
        'unreadCount': 0,
      });
    } catch (_) {
      return null;
    }
  }

  Future<List<ChatMessage>> messages(String conversationId,
      {DateTime? before, int limit = 50}) async {
    final api = this.api;
    if (!live || api == null) return const [];
    try {
      final r = await api.getList(
        '/messages/conversations/$conversationId/messages',
        query: {
          'limit': limit,
          'before': ?before?.toUtc().toIso8601String(),
        },
      );
      return safeParseList(r.data, ChatMessage.fromMap, tag: 'messages');
    } catch (_) {
      return const [];
    }
  }

  Future<ChatMessage?> send(String conversationId, String body) async {
    final api = this.api;
    if (!live || api == null) return null;
    try {
      final data = await api.post(
        '/messages/conversations/$conversationId/send',
        body: {'body': body},
      );
      if (data is! Map<String, dynamic>) return null;
      return ChatMessage.fromMap(data);
    } catch (_) {
      return null;
    }
  }
}
