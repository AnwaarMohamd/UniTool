import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.content,
    required this.isRead,
    required this.createdAt,
    this.itemId,
    this.rentalId,
    this.purchaseId,
    this.conversationId,
    this.actorId,
    this.actorName,
  });

  final String id;
  final String type;
  final String content;
  final bool isRead;
  final DateTime createdAt;
  final String? itemId;
  final String? rentalId;
  final String? purchaseId;
  final String? conversationId;
  final String? actorId;
  final String? actorName;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      isRead: json['is_read'] == true,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      itemId: json['item_id']?.toString(),
      rentalId: json['rental_id']?.toString(),
      purchaseId: json['purchase_id']?.toString(),
      conversationId: json['conversation_id']?.toString(),
      actorId: json['actor_id']?.toString(),
      actorName: json['actor_name']?.toString(),
    );
  }
}

class NotificationRepository {
  NotificationRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  String? get _userId => _supabase.auth.currentUser?.id;

  Stream<List<AppNotification>> watchNotifications() {
    final userId = _userId;
    if (userId == null) return Stream.value(const []);

    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map(
          (rows) => rows
              .map((row) => AppNotification.fromJson(row))
              .toList(growable: false),
        );
  }

  Stream<int> watchUnreadCount() {
    return watchNotifications().map(
      (notifications) =>
          notifications.where((notification) => !notification.isRead).length,
    );
  }

  Future<void> createNotification({
    required String userId,
    required String type,
    required String content,
    String? actorId,
    String? itemId,
    String? rentalId,
    String? purchaseId,
    String? conversationId,
  }) async {
    final payload = <String, dynamic>{
      'user_id': userId,
      'content': content,
      'actor_id': actorId,
      'item_id': itemId,
      'rental_id': rentalId,
      'purchase_id': purchaseId,
      'conversation_id': conversationId,
      'is_read': false,
    };

    for (final candidateType in _typeCandidates(type)) {
      final candidatePayload = Map<String, dynamic>.from(payload);
      while (true) {
        try {
          await _supabase.from('notifications').insert({
            ...candidatePayload,
            'type': candidateType,
          });
          return;
        } on PostgrestException catch (error) {
          if (_isMissingColumn(error, 'conversation_id')) {
            candidatePayload.remove('conversation_id');
            continue;
          }
          if (_isMissingColumn(error, 'purchase_id')) {
            candidatePayload.remove('purchase_id');
            continue;
          }
          if (error.code != '23514') rethrow;
          break;
        }
      }
    }
  }

  Future<void> markAsRead(String notificationId) async {
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  Future<void> markAllAsRead() async {
    final userId = _userId;
    if (userId == null) return;

    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  Future<void> deleteNotification(String notificationId) async {
    await _supabase.from('notifications').delete().eq('id', notificationId);
  }

  Future<void> deleteAllNotifications() async {
    final userId = _userId;
    if (userId == null) return;
    await _supabase.from('notifications').delete().eq('user_id', userId);
  }

  List<String> _typeCandidates(String type) {
    final normalizedType = _normalizeType(type);
    return [
      normalizedType,
      if (normalizedType != type) type,
      'system',
      'account',
      'general',
    ].toSet().toList(growable: false);
  }

  String _normalizeType(String type) {
    final normalized = type.trim().toLowerCase();
    if (normalized.startsWith('rental_')) return 'rental';
    if (normalized.startsWith('purchase_')) return 'purchase';
    if (normalized.startsWith('item_')) return 'item';
    if (normalized == 'new_message' || normalized == 'conversation_started') {
      return 'message';
    }
    return normalized.isEmpty ? 'system' : normalized;
  }

  bool _isMissingColumn(PostgrestException error, String column) {
    final message = error.message.toLowerCase();
    return error.code == 'PGRST204' && message.contains(column);
  }
}
