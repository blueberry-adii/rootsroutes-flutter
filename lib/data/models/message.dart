class MessageContact {
  final String userId;
  final String name;
  final String? profileImage;
  final String role; // TOURIST | GUIDE | ADMIN
  final String gender; // MALE | FEMALE | OTHER | PREFER_NOT_TO_SAY
  final bool isVerified;
  final String? location;
  final List<String> languages;
  final List<String> specializations;
  final bool isLocal;

  const MessageContact({
    required this.userId,
    required this.name,
    required this.profileImage,
    required this.role,
    required this.gender,
    required this.isVerified,
    required this.location,
    required this.languages,
    required this.specializations,
    required this.isLocal,
  });

  factory MessageContact.fromMap(Map<String, dynamic> m) => MessageContact(
        userId: m['userId'] as String? ?? '',
        name: m['name'] as String? ?? 'User',
        profileImage: m['profileImage'] as String?,
        role: (m['role'] as String?) ?? 'TOURIST',
        gender: (m['gender'] as String?) ?? 'PREFER_NOT_TO_SAY',
        isVerified: (m['isVerified'] as bool?) ?? false,
        location: m['location'] as String?,
        languages: (m['languages'] is List)
            ? (m['languages'] as List).whereType<String>().toList()
            : const [],
        specializations: (m['specializations'] is List)
            ? (m['specializations'] as List).whereType<String>().toList()
            : const [],
        isLocal: (m['isLocal'] as bool?) ?? false,
      );
}

class Conversation {
  final String id;
  final MessageContact other;
  final DateTime lastMessageAt;
  final String? lastMessageBody;
  final String? lastMessageSenderId;
  final int unreadCount;

  const Conversation({
    required this.id,
    required this.other,
    required this.lastMessageAt,
    required this.lastMessageBody,
    required this.lastMessageSenderId,
    required this.unreadCount,
  });

  factory Conversation.fromMap(Map<String, dynamic> m) {
    final other = m['other'] is Map
        ? MessageContact.fromMap((m['other'] as Map).cast<String, dynamic>())
        : const MessageContact(
            userId: '',
            name: 'User',
            profileImage: null,
            role: 'TOURIST',
            gender: 'PREFER_NOT_TO_SAY',
            isVerified: false,
            location: null,
            languages: [],
            specializations: [],
            isLocal: false,
          );
    final last = m['lastMessage'] is Map
        ? (m['lastMessage'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    return Conversation(
      id: m['id'] as String? ?? '',
      other: other,
      lastMessageAt:
          DateTime.tryParse(m['lastMessageAt'] as String? ?? '') ??
              DateTime.now(),
      lastMessageBody: last['body'] as String?,
      lastMessageSenderId: last['senderId'] as String?,
      unreadCount: (m['unreadCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        id: m['id'] as String? ?? '',
        conversationId: m['conversationId'] as String? ?? '',
        senderId: m['senderId'] as String? ?? '',
        body: m['body'] as String? ?? '',
        isRead: (m['isRead'] as bool?) ?? false,
        createdAt:
            DateTime.tryParse(m['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}
