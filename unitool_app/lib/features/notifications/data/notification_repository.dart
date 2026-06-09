import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.content,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String content;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'account',
      content: json['content']?.toString() ?? '',
      isRead: json['is_read'] == true,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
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
  }) async {
    final payload = {
      'user_id': userId,
      'content': content,
      'actor_id': actorId,
      'item_id': itemId,
      'rental_id': rentalId,
      'is_read': false,
    };

    for (final candidateType in _typeCandidates(type)) {
      try {
        await _supabase.from('notifications').insert({
          ...payload,
          'type': candidateType,
        });
        return;
      } on PostgrestException catch (error) {
        if (error.code != '23514') rethrow;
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
}
