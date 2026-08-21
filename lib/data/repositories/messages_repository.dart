import '../api/api_client.dart';
import '../api/safe_parse.dart';
import '../models/message.dart';

/// `GET/POST /messages/...` — direct peer-to-peer texts.
/// Backend-only: returns empty lists / null on any transport failure so
/// the calling UI can render its retry state.
class MessagesRepository {
  final ApiClient _api;

  const MessagesRepository({required ApiClient api}) : _api = api;
  // ignore_for_file: prefer_initializing_formals

  Future<List<MessageContact>> contacts({
    String? search,
    String? city,
    bool localsOnly = false,
  }) async {
    try {
      final r = await _api.getList('/messages/contacts', query: {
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
    try {
      final r = await _api.getList('/messages/conversations');
      return safeParseList(r.data, Conversation.fromMap, tag: 'conversations');
    } catch (_) {
      return const [];
    }
  }

  /// Open (or create) a 1:1 conversation with [otherUserId]. Returns null
  /// on failure so the caller can show a snack.
  Future<Conversation?> openConversation(String otherUserId) async {
    try {
      final data = await _api.post('/messages/conversations',
          body: {'otherUserId': otherUserId});
      if (data is! Map<String, dynamic>) return null;
      // Backend returns the conversation shell without lastMessage/unreadCount;
      // pad it out to keep the model happy.
      return Conversation.fromMap({...data, 'unreadCount': 0});
    } catch (_) {
      return null;
    }
  }

  Future<List<ChatMessage>> messages(
    String conversationId, {
    DateTime? before,
    int limit = 50,
  }) async {
    try {
      final r = await _api.getList(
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
    try {
      final data = await _api.post(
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
