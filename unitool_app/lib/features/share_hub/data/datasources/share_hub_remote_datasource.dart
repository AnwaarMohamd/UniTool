import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/share_hub_request.dart';
import '../../domain/entities/share_hub_offer.dart';

class ShareHubRemoteDataSource {
  final SupabaseClient supabase = Supabase.instance.client;

  static const String _needOfferSelect = '''
            *,
            profiles!need_offers_user_id_fkey (
              id,
              full_name,
              avatar_url
            )
          ''';

  // Get current user ID
  String? get _currentUserId => supabase.auth.currentUser?.id;

  // ============================================
  // REQUEST OPERATIONS
  // ============================================

  Future<List<ShareHubRequest>> getRequests({
    NeedPriority? priority,
    RequestStatus? status,
    String? category,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      // Build base query
      var query = supabase.from('campus_needs').select('''
            *,
            profiles!inner (
              id,
              full_name,
              university
            )
          ''');

      // Apply filters before ordering
      if (priority != null) {
        query = query.eq('priority', priority.toJson);
      }

      if (status != null) {
        query = query.eq('status', status.toJson);
      }

      if (category != null && category.isNotEmpty) {
        query = query.eq('category', category);
      }

      // Apply ordering and pagination
      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return response.map((json) {
        debugPrint('REQUEST JSON => $json');
        final profile = json['profiles'];

        final requestStatus = _safeParseRequestStatus(json['status']);
        final needPriority = _safeParseNeedPriority(json['priority']);

        return ShareHubRequest(
          id: json['id']?.toString() ?? '',
          userId: json['user_id']?.toString() ?? '',
          userName: profile?['full_name']?.toString() ?? 'Unknown User',
          userUniversity: profile?['university']?.toString() ?? 'Unknown',
          description: json['description']?.toString() ?? '',
          priority: needPriority,
          category: json['category']?.toString() ?? 'Other',
          likesCount: json['likes_count'] ?? 0,
          offersCount: json['offers_count'] ?? 0,
          status: requestStatus,
          createdAt: DateTime.parse(
            json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
          ),
          updatedAt: DateTime.parse(
            json['updated_at']?.toString() ?? DateTime.now().toIso8601String(),
          ),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to get requests: $e');
    }
  }

  Future<ShareHubRequest> getRequestById(String requestId) async {
    try {
      final response = await supabase
          .from('campus_needs')
          .select('''
            *,
            profiles!inner (
              id,
              full_name,
              university
            )
          ''')
          .eq('id', requestId)
          .single();

      final profile = response['profiles'];
      return ShareHubRequest(
        id: response['id'] as String,
        userId: response['user_id'] as String,
        userName: profile?['full_name'] ?? 'Unknown User',
        userUniversity: profile?['university'] ?? 'Unknown',
        description: response['description'] as String,
        priority: _parseNeedPriority(
          response['priority'] as String? ?? 'normal',
        ),
        category: response['category'] as String? ?? 'Other',
        likesCount: response['likes_count'] ?? 0,
        offersCount: response['offers_count'] ?? 0,
        status: _parseRequestStatus(response['status'] as String? ?? 'open'),
        createdAt: DateTime.parse(response['created_at'] as String),
        updatedAt: DateTime.parse(response['updated_at'] as String),
      );
    } catch (e) {
      throw Exception('Failed to get request: $e');
    }
  }

  Future<ShareHubRequest> createRequest({
    required String description,
    required NeedPriority priority,
    required String category,
  }) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final insertPayload = {
        'user_id': _currentUserId,
        'description': description,
        'priority': priority.toJson,
        'category': category,
        'status': RequestStatus.active.toJson,
        'likes_count': 0,
        'offers_count': 0,
      };

      debugPrint('=== DATASOURCE: createRequest() ===');
      debugPrint('Priority enum: $priority');
      debugPrint('Priority JSON: ${priority.toJson}');
      debugPrint('Status enum: ${RequestStatus.active}');
      debugPrint('Status JSON: ${RequestStatus.active.toJson}');
      debugPrint('Insert payload: $insertPayload');
      debugPrint('Current user ID: $_currentUserId');

      final response = await supabase
          .from('campus_needs')
          .insert(insertPayload)
          .select('''
            *,
            profiles!inner (
              id,
              full_name,
              university
            )
          ''')
          .single();

      debugPrint('Supabase insert response: $response');

      final profile = response['profiles'];
      debugPrint('Parsed request successfully');
      return ShareHubRequest(
        id: response['id'] as String,
        userId: response['user_id'] as String,
        userName: profile?['full_name'] ?? 'Unknown User',
        userUniversity: profile?['university'] ?? 'Unknown',
        description: response['description'] as String,
        priority: _parseNeedPriority(
          response['priority'] as String? ?? 'normal',
        ),
        category: response['category'] as String? ?? 'Other',
        likesCount: response['likes_count'] ?? 0,
        offersCount: response['offers_count'] ?? 0,
        status: _parseRequestStatus(response['status'] as String? ?? 'open'),
        createdAt: DateTime.parse(response['created_at'] as String),
        updatedAt: DateTime.parse(response['updated_at'] as String),
      );
    } catch (e) {
      debugPrint('=== DATASOURCE: createRequest() ERROR ===');
      debugPrint('Error type: ${e.runtimeType}');
      debugPrint('Error message: $e');
      if (e is PostgrestException) {
        debugPrint('PostgrestException details:');
        debugPrint('  Code: ${e.code}');
        debugPrint('  Message: ${e.message}');
        debugPrint('  Details: ${e.details}');
        debugPrint('  Hint: ${e.hint}');
      }
      throw Exception('Failed to create request: $e');
    }
  }

  Future<void> updateRequest(
    String requestId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await supabase.from('campus_needs').update(updates).eq('id', requestId);
    } catch (e) {
      throw Exception('Failed to update request: $e');
    }
  }

  Future<void> deleteRequest(String requestId) async {
    try {
      await supabase.from('campus_needs').delete().eq('id', requestId);
    } catch (e) {
      throw Exception('Failed to delete request: $e');
    }
  }

  // ============================================
  // LIKE OPERATIONS
  // ============================================

  Future<void> likeRequest(String requestId) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      debugPrint('DATASOURCE: Liking request $requestId');

      try {
        await supabase.from('campus_need_likes').insert({
          'need_id': requestId,
          'user_id': _currentUserId,
        });
        debugPrint('DATASOURCE: Like inserted successfully');
      } on PostgrestException catch (e) {
        // Handle duplicate key error (already liked)
        if (e.code == '23505' || e.message.contains('duplicate key')) {
          debugPrint(
            'DATASOURCE: Already liked (duplicate key), treating as success',
          );
          return;
        }
        rethrow;
      }

      // Increment likes count
      await supabase.rpc(
        'increment_need_likes',
        params: {'need_id': requestId},
      );
      debugPrint('DATASOURCE: Likes count incremented');
    } catch (e) {
      debugPrint('DATASOURCE: Failed to like request: $e');
      throw Exception('Failed to like request: $e');
    }
  }

  Future<void> unlikeRequest(String requestId) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final wasLiked = await hasLikedRequest(requestId);
      if (!wasLiked) return;

      await supabase
          .from('campus_need_likes')
          .delete()
          .eq('need_id', requestId)
          .eq('user_id', _currentUserId!);

      // Decrement likes count
      await supabase.rpc(
        'decrement_need_likes',
        params: {'need_id': requestId},
      );
    } catch (e) {
      throw Exception('Failed to unlike request: $e');
    }
  }

  Future<bool> hasLikedRequest(String requestId) async {
    try {
      if (_currentUserId == null) {
        return false;
      }

      final response = await supabase
          .from('campus_need_likes')
          .select()
          .eq('need_id', requestId)
          .eq('user_id', _currentUserId!)
          .maybeSingle();

      return response != null;
    } catch (e) {
      return false;
    }
  }

  Future<List<String>> getLikedRequestIds() async {
    try {
      if (_currentUserId == null) {
        return [];
      }

      final response = await supabase
          .from('campus_need_likes')
          .select('need_id')
          .eq('user_id', _currentUserId!);

      return response.map((json) => json['need_id'] as String).toList();
    } catch (e) {
      return [];
    }
  }

  // ============================================
  // OFFER OPERATIONS
  // ============================================

  Future<List<ShareHubOffer>> getOffers(String requestId) async {
    try {
      final response = await supabase
          .from('need_offers')
          .select(_needOfferSelect)
          .eq('need_id', requestId)
          .neq('status', OfferStatus.rejected.toJson)
          .order('created_at', ascending: false);

      return response.map(_mapNeedOffer).toList();
    } catch (e) {
      throw Exception('Failed to get offers: $e');
    }
  }

  Future<ShareHubOffer> createOffer({
    required String needId,
    required String message,
    required OfferType offerType,
    double? price,
    String? rentalPeriod,
    String? imagePath,
  }) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final existingOffer = await supabase
          .from('need_offers')
          .select('id')
          .eq('need_id', needId)
          .eq('user_id', _currentUserId!)
          .maybeSingle();

      if (existingOffer != null) {
        throw Exception('You already submitted an offer for this need.');
      }

      final imageUrl = await _uploadOfferImage(imagePath);

      final response = await supabase
          .from('need_offers')
          .insert({
            'need_id': needId,
            'user_id': _currentUserId,
            'message': message,
            'image_url': imageUrl,
            'offer_type': offerType.toJson,
            'price': price,
            'rental_period': rentalPeriod,
            'payment_status': 'pending',
            'status': OfferStatus.pending.toJson,
          })
          .select(_needOfferSelect)
          .single();

      return _mapNeedOffer(response);
    } catch (e) {
      throw Exception('Failed to create offer: $e');
    }
  }

  Future<void> updateOffer({
    required String offerId,
    String? message,
    String? imagePath,
    OfferType? offerType,
    double? price,
    String? rentalPeriod,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (message != null) updates['message'] = message;
      if (imagePath != null)
        updates['image_url'] = await _uploadOfferImage(imagePath);
      if (offerType != null) updates['offer_type'] = offerType.toJson;
      if (price != null) updates['price'] = price;
      if (rentalPeriod != null) updates['rental_period'] = rentalPeriod;

      await supabase.from('need_offers').update(updates).eq('id', offerId);
    } catch (e) {
      throw Exception('Failed to update offer: $e');
    }
  }

  Future<void> updateOfferStatus(
    String offerId,
    OfferStatus status, {
    String? rejectionReason,
  }) async {
    try {
      final updates = <String, dynamic>{'status': status.toJson};
      if (status == OfferStatus.rejected &&
          rejectionReason != null &&
          rejectionReason.trim().isNotEmpty) {
        updates['rejection_reason'] = rejectionReason.trim();
      }

      await supabase
          .from('need_offers')
          .update(updates)
          .eq('id', offerId);
    } catch (e) {
      throw Exception('Failed to update offer status: $e');
    }
  }

  Future<void> withdrawOffer(String offerId) async {
    try {
      await updateOfferStatus(offerId, OfferStatus.withdrawn);
    } catch (e) {
      throw Exception('Failed to withdraw offer: $e');
    }
  }

  Future<void> acceptOffer(String needId, String offerId) async {
    try {
      final offer = await supabase
          .from('need_offers')
          .select('id, status')
          .eq('need_id', needId)
          .eq('id', offerId)
          .maybeSingle();

      if (offer == null) {
        throw Exception('This offer was not found.');
      }

      final currentOfferStatus = offer['status']?.toString().toLowerCase();
      if (currentOfferStatus == OfferStatus.accepted.toJson) {
        return;
      }
      if (currentOfferStatus != OfferStatus.pending.toJson) {
        throw Exception('This offer is no longer pending.');
      }

      await supabase
          .from('campus_needs')
          .update({'status': RequestStatus.completed.toJson})
          .eq('id', needId);

      await supabase
          .from('need_offers')
          .update({'status': OfferStatus.accepted.toJson})
          .eq('id', offerId)
          .eq('need_id', needId);

      await supabase
          .from('need_offers')
          .update({'status': OfferStatus.rejected.toJson})
          .eq('need_id', needId)
          .neq('id', offerId)
          .eq('status', OfferStatus.pending.toJson);
    } catch (e) {
      throw Exception('Failed to accept offer: $e');
    }
  }

  // ============================================
  // SAVED NEEDS OPERATIONS
  // ============================================

  Future<void> saveNeed(String needId) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      await supabase.from('saved_needs').insert({
        'user_id': _currentUserId,
        'need_id': needId,
      });
    } catch (e) {
      throw Exception('Failed to save need: $e');
    }
  }

  Future<void> unsaveNeed(String needId) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      await supabase
          .from('saved_needs')
          .delete()
          .eq('need_id', needId)
          .eq('user_id', _currentUserId!);
    } catch (e) {
      throw Exception('Failed to unsave need: $e');
    }
  }

  Future<List<ShareHubRequest>> getSavedNeeds() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final response = await supabase
          .from('saved_needs')
          .select('''
            need_id,
            campus_needs!inner (
              *,
              profiles!inner (
                id,
                full_name,
                university
              )
            )
          ''')
          .eq('user_id', _currentUserId!)
          .order('created_at', ascending: false);

      return response.map((json) {
        final need = json['campus_needs'];
        final profile = need['profiles'];

        return ShareHubRequest(
          id: need['id'] as String,
          userId: need['user_id'] as String,
          userName: profile?['full_name'] ?? 'Unknown User',
          userUniversity: profile?['university'] ?? 'Unknown',
          description: need['description'] as String,
          priority: _parseNeedPriority(need['priority'] as String? ?? 'normal'),
          category: need['category'] as String? ?? 'Other',
          likesCount: need['likes_count'] ?? 0,
          offersCount: need['offers_count'] ?? 0,
          status: _parseRequestStatus(need['status'] as String? ?? 'open'),
          createdAt: DateTime.parse(need['created_at'] as String),
          updatedAt: DateTime.parse(need['updated_at'] as String),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to get saved needs: $e');
    }
  }

  Future<bool> isNeedSaved(String needId) async {
    try {
      if (_currentUserId == null) {
        return false;
      }

      final response = await supabase
          .from('saved_needs')
          .select()
          .eq('need_id', needId)
          .eq('user_id', _currentUserId!)
          .maybeSingle();

      return response != null;
    } catch (e) {
      return false;
    }
  }

  // ============================================
  // REPORT OPERATIONS
  // ============================================

  Future<void> reportNeed(String needId, String reason) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      await supabase.from('need_reports').insert({
        'need_id': needId,
        'reporter_id': _currentUserId,
        'reason': reason,
        'status': 'pending',
      });
    } catch (e) {
      throw Exception('Failed to report need: $e');
    }
  }

  Future<void> reportOffer(String offerId, String reason) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      await supabase.from('offer_reports').insert({
        'offer_id': offerId,
        'reporter_id': _currentUserId,
        'reason': reason,
        'status': 'pending',
      });
    } catch (e) {
      throw Exception('Failed to report offer: $e');
    }
  }

  // ============================================
  // USER OPERATIONS
  // ============================================

  Future<List<ShareHubRequest>> getMyRequests() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final response = await supabase
          .from('campus_needs')
          .select('''
            *,
            profiles!inner (
              id,
              full_name,
              university
            )
          ''')
          .eq('user_id', _currentUserId!)
          .order('created_at', ascending: false);

      return response.map((json) {
        final profile = json['profiles'];
        return ShareHubRequest(
          id: json['id'] as String,
          userId: json['user_id'] as String,
          userName: profile?['full_name'] ?? 'Unknown User',
          userUniversity: profile?['university'] ?? 'Unknown',
          description: json['description'] as String,
          priority: _parseNeedPriority(json['priority'] as String? ?? 'normal'),
          category: json['category'] as String? ?? 'Other',
          likesCount: json['likes_count'] ?? 0,
          offersCount: json['offers_count'] ?? 0,
          status: _parseRequestStatus(json['status'] as String? ?? 'open'),
          createdAt: DateTime.parse(json['created_at'] as String),
          updatedAt: DateTime.parse(json['updated_at'] as String),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to get my requests: $e');
    }
  }

  Future<List<ShareHubOffer>> getMyOffers() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final response = await supabase
          .from('need_offers')
          .select(_needOfferSelect)
          .eq('user_id', _currentUserId!)
          .neq('status', OfferStatus.rejected.toJson)
          .order('created_at', ascending: false);

      return response.map(_mapNeedOffer).toList();
    } catch (e) {
      throw Exception('Failed to get my offers: $e');
    }
  }

  // ============================================
  // HELPER METHODS
  // ============================================

  Future<String?> _uploadOfferImage(String? imagePath) async {
    final userId = _currentUserId;
    if (imagePath == null || imagePath.isEmpty) return null;
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }
    if (userId == null) return imagePath;

    final storage = supabase.storage.from('item-images');
    final file = File(imagePath);
    if (!file.existsSync()) {
      throw Exception('Selected offer image could not be found.');
    }

    final fileName = _sanitizeFileName(imagePath.split(RegExp(r'[\\/]')).last);
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final path = 'share-hub-offers/$userId/${timestamp}_$fileName';

    await storage.upload(
      path,
      file,
      fileOptions: FileOptions(
        upsert: false,
        contentType: _contentTypeFor(fileName),
      ),
    );
    return storage.getPublicUrl(path);
  }

  String _sanitizeFileName(String fileName) {
    final sanitized = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return sanitized.isEmpty ? 'offer_image.jpg' : sanitized;
  }

  String _contentTypeFor(String fileName) {
    final lowerName = fileName.toLowerCase();
    if (lowerName.endsWith('.png')) return 'image/png';
    if (lowerName.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  ShareHubOffer _mapNeedOffer(Map<String, dynamic> json) {
    final profile = json['profiles'];

    return ShareHubOffer(
      id: json['id']?.toString() ?? '',
      needId: json['need_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      userName: profile?['full_name']?.toString() ?? 'Unknown User',
      userUniversity: '',
      message: json['message']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      offerType: _parseOfferType(json['offer_type']?.toString() ?? 'sale'),
      price: _parsePrice(json['price']),
      rentalPeriod: json['rental_period']?.toString(),
      status: _parseOfferStatus(json['status']?.toString() ?? 'pending'),
      createdAt: DateTime.parse(
        json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updated_at']?.toString() ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  double? _parsePrice(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  NeedPriority _safeParseNeedPriority(dynamic value) {
    try {
      if (value == null) return NeedPriority.normal;
      final str = value.toString().toLowerCase();
      switch (str) {
        case 'low':
          return NeedPriority.low;
        case 'medium':
        case 'normal':
          return NeedPriority.normal;
        case 'urgent':
          return NeedPriority.urgent;
        default:
          return NeedPriority.normal;
      }
    } catch (e) {
      return NeedPriority.normal;
    }
  }

  RequestStatus _safeParseRequestStatus(dynamic value) {
    try {
      if (value == null) return RequestStatus.active;
      final str = value.toString().toLowerCase();
      switch (str) {
        case 'open':
        case 'active':
          return RequestStatus.active;
        case 'accepted':
          return RequestStatus.completed;
        case 'completed':
          return RequestStatus.completed;
        default:
          return RequestStatus.active;
      }
    } catch (e) {
      return RequestStatus.active;
    }
  }

  NeedPriority _parseNeedPriority(String value) {
    switch (value.toLowerCase()) {
      case 'low':
        return NeedPriority.low;
      case 'medium':
      case 'normal':
        return NeedPriority.normal;
      case 'urgent':
        return NeedPriority.urgent;
      default:
        return NeedPriority.normal;
    }
  }

  RequestStatus _parseRequestStatus(String value) {
    switch (value.toLowerCase()) {
      case 'open':
      case 'active':
        return RequestStatus.active;
      case 'accepted':
        return RequestStatus.completed;
      case 'completed':
        return RequestStatus.completed;
      default:
        return RequestStatus.active;
    }
  }

  OfferType _parseOfferType(String value) {
    switch (value.toLowerCase()) {
      case 'sale':
        return OfferType.sale;
      case 'rent':
      case 'rental':
        return OfferType.rental;
      default:
        return OfferType.sale;
    }
  }

  OfferStatus _parseOfferStatus(String value) {
    switch (value.toLowerCase()) {
      case 'pending':
        return OfferStatus.pending;
      case 'accepted':
        return OfferStatus.accepted;
      case 'rejected':
        return OfferStatus.rejected;
      case 'withdrawn':
        return OfferStatus.withdrawn;
      default:
        return OfferStatus.pending;
    }
  }
}
