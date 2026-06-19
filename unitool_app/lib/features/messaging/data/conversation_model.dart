class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.participantId,
    required this.participantName,
    required this.participantAvatar,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCount,
  });

  final String id;
  final String participantId;
  final String participantName;
  final String participantAvatar;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  factory ConversationSummary.fromCache(Map<String, dynamic> json) {
    return ConversationSummary(
      id: json['id']?.toString() ?? '',
      participantId: json['participantId']?.toString() ?? '',
      participantName: json['participantName']?.toString() ?? 'Student',
      participantAvatar:
          json['participantAvatar']?.toString() ??
          'https://ui-avatars.com/api/?name=Student',
      lastMessage: json['lastMessage']?.toString() ?? 'No messages yet',
      lastMessageAt: DateTime.tryParse(
        json['lastMessageAt']?.toString() ?? '',
      )?.toLocal(),
      unreadCount: (json['unreadCount'] is num)
          ? (json['unreadCount'] as num).toInt()
          : 0,
    );
  }

  Map<String, dynamic> toCache() {
    return {
      'id': id,
      'participantId': participantId,
      'participantName': participantName,
      'participantAvatar': participantAvatar,
      'lastMessage': lastMessage,
      'lastMessageAt': lastMessageAt?.toIso8601String(),
      'unreadCount': unreadCount,
    };
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    required this.status,
    required this.createdAt,
    this.attachmentUrl,
    this.attachmentType,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final String status;
  final DateTime createdAt;
  final String? attachmentUrl;
  final String? attachmentType;

  bool get hasAttachment =>
      attachmentUrl != null && attachmentUrl!.trim().isNotEmpty;

  bool get isImageAttachment {
    final type = attachmentType?.toLowerCase() ?? '';
    return type.startsWith('image') ||
        attachmentUrl!.toLowerCase().contains('.png') ||
        attachmentUrl!.toLowerCase().contains('.jpg') ||
        attachmentUrl!.toLowerCase().contains('.jpeg') ||
        attachmentUrl!.toLowerCase().contains('.webp');
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversation_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      status: json['status']?.toString() ?? 'sent',
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      attachmentUrl: json['attachment_url']?.toString(),
      attachmentType: json['attachment_type']?.toString(),
    );
  }
}
