class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.participantId,
    required this.participantName,
    required this.participantAvatar,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCount,
    this.productChatInfo,
  });

  final String id;
  final String participantId;
  final String participantName;
  final String participantAvatar;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final ProductChatInfo? productChatInfo;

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
      productChatInfo: json['productChatInfo'] != null
          ? ProductChatInfo.fromJson(
              Map<String, dynamic>.from(json['productChatInfo']),
            )
          : null,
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
      'productChatInfo': productChatInfo?.toJson(),
    };
  }

  ConversationSummary copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
    ProductChatInfo? productChatInfo,
  }) {
    return ConversationSummary(
      id: id,
      participantId: participantId,
      participantName: participantName,
      participantAvatar: participantAvatar,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      productChatInfo: productChatInfo ?? this.productChatInfo,
    );
  }
}

class ProductChatInfo {
  const ProductChatInfo({
    required this.productName,
    required this.productPrice,
    this.productImage,
    this.sellerName,
    this.offerType,
  });

  final String productName;
  final double productPrice;
  final String? productImage;
  final String? sellerName;
  final String? offerType; // 'Sale' or 'Rental'

  factory ProductChatInfo.fromJson(Map<String, dynamic> json) {
    return ProductChatInfo(
      productName: json['productName']?.toString() ?? '',
      productPrice: (json['productPrice'] is num)
          ? (json['productPrice'] as num).toDouble()
          : 0.0,
      productImage: json['productImage']?.toString(),
      sellerName: json['sellerName']?.toString(),
      offerType: json['offerType']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productName': productName,
      'productPrice': productPrice,
      'productImage': productImage,
      'sellerName': sellerName,
      'offerType': offerType,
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
        (attachmentUrl != null &&
            attachmentUrl!.toLowerCase().contains('.png')) ||
        (attachmentUrl != null &&
            attachmentUrl!.toLowerCase().contains('.jpg')) ||
        (attachmentUrl != null &&
            attachmentUrl!.toLowerCase().contains('.jpeg')) ||
        (attachmentUrl != null &&
            attachmentUrl!.toLowerCase().contains('.webp'));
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
