import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/share_hub_request.dart';
import '../../domain/entities/share_hub_offer.dart';

class ShareHubRemoteDataSource {
  final SupabaseClient supabase = Supabase.instance.client;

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
      var query = supabase
          .from('campus_needs')
          .select('''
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
          acceptedOfferId: json['accepted_offer_id']?.toString(),
          createdAt: DateTime.parse(json['created_at']?.toString() ?? DateTime.now().toIso8601String()),
          updatedAt: DateTime.parse(json['updated_at']?.toString() ?? DateTime.now().toIso8601String()),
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
        priority: _parseNeedPriority(response['priority'] as String? ?? 'normal'),
        category: response['category'] as String? ?? 'Other',
        likesCount: response['likes_count'] ?? 0,
        offersCount: response['offers_count'] ?? 0,
        status: _parseRequestStatus(response['status'] as String? ?? 'open'),
        acceptedOfferId: response['accepted_offer_id'] as String?,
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
        priority: _parseNeedPriority(response['priority'] as String? ?? 'normal'),
        category: response['category'] as String? ?? 'Other',
        likesCount: response['likes_count'] ?? 0,
        offersCount: response['offers_count'] ?? 0,
        status: _parseRequestStatus(response['status'] as String? ?? 'open'),
        acceptedOfferId: response['accepted_offer_id'] as String?,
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

  Future<void> updateRequest(String requestId, Map<String, dynamic> updates) async {
    try {
      await supabase
          .from('campus_needs')
          .update(updates)
          .eq('id', requestId);
    } catch (e) {
      throw Exception('Failed to update request: $e');
    }
  }

  Future<void> deleteRequest(String requestId) async {
    try {
      await supabase
          .from('campus_needs')
          .delete()
          .eq('id', requestId);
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
          debugPrint('DATASOURCE: Already liked (duplicate key), treating as success');
          return;
        }
        rethrow;
      }

      // Increment likes count
      await supabase.rpc('increment_need_likes', params: {
        'need_id': requestId,
      });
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

      await supabase
          .from('campus_need_likes')
          .delete()
          .eq('need_id', requestId)
          .eq('user_id', _currentUserId!);

      // Decrement likes count
      await supabase.rpc('decrement_need_likes', params: {
        'need_id': requestId,
      });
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
          .from('campus_need_offers')
          .select('''
            *,
            profiles!inner (
              id,
              full_name,
              university
            )
          ''')
          .eq('need_id', requestId)
          .order('created_at', ascending: false);

      return response.map((json) {
        final profile = json['profiles'];
        return ShareHubOffer(
          id: json['id'] as String,
          needId: json['need_id'] as String,
          userId: json['user_id'] as String,
          userName: profile?['full_name'] ?? 'Unknown User',
          userUniversity: profile?['university'] ?? 'Unknown',
          productName: json['product_name'] as String? ?? '',
          productDescription: json['product_description'] as String? ?? '',
          productImages: List<String>.from(json['product_images'] ?? []),
          offerType: _parseOfferType(json['offer_type'] as String? ?? 'Sale'),
          price: json['price']?.toDouble(),
          message: json['message'] as String?,
          status: _parseOfferStatus(json['status'] as String? ?? 'pending'),
          createdAt: DateTime.parse(json['created_at'] as String),
          updatedAt: DateTime.parse(json['updated_at'] as String),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to get offers: $e');
    }
  }

  Future<ShareHubOffer> createOffer({
    required String needId,
    required String productName,
    required String productDescription,
    required OfferType offerType,
    double? price,
    String? message,
    List<String> productImages = const [],
  }) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final response = await supabase
          .from('campus_need_offers')
          .insert({
            'need_id': needId,
            'user_id': _currentUserId,
            'product_name': productName,
            'product_description': productDescription,
            'product_images': productImages,
            'offer_type': offerType.toJson,
            'price': price,
            'message': message,
            'status': OfferStatus.pending.toJson,
          })
          .select('''
            *,
            profiles!inner (
              id,
              full_name,
              university
            )
          ''')
          .single();

      final profile = response['profiles'];
      return ShareHubOffer(
        id: response['id'] as String,
        needId: response['need_id'] as String,
        userId: response['user_id'] as String,
        userName: profile?['full_name'] ?? 'Unknown User',
        userUniversity: profile?['university'] ?? 'Unknown',
        productName: response['product_name'] as String? ?? '',
        productDescription: response['product_description'] as String? ?? '',
        productImages: List<String>.from(response['product_images'] ?? []),
        offerType: _parseOfferType(response['offer_type'] as String? ?? 'Sale'),
        price: response['price']?.toDouble(),
        message: response['message'] as String?,
        status: _parseOfferStatus(response['status'] as String),
        createdAt: DateTime.parse(response['created_at'] as String),
        updatedAt: DateTime.parse(response['updated_at'] as String),
      );
    } catch (e) {
      throw Exception('Failed to create offer: $e');
    }
  }

  Future<void> updateOffer({
    required String offerId,
    String? productName,
    String? productDescription,
    List<String>? productImages,
    OfferType? offerType,
    double? price,
    String? message,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (productName != null) updates['product_name'] = productName;
      if (productDescription != null) updates['product_description'] = productDescription;
      if (productImages != null) updates['product_images'] = productImages;
      if (offerType != null) updates['offer_type'] = offerType.toJson;
      if (price != null) updates['price'] = price;
      if (message != null) updates['message'] = message;

      await supabase
          .from('campus_need_offers')
          .update(updates)
          .eq('id', offerId);
    } catch (e) {
      throw Exception('Failed to update offer: $e');
    }
  }

  Future<void> updateOfferStatus(String offerId, OfferStatus status) async {
    try {
      await supabase
          .from('campus_need_offers')
          .update({'status': status.toJson})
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
      // Update need status to accepted
      await supabase
          .from('campus_needs')
          .update({'status': RequestStatus.accepted.toJson, 'accepted_offer_id': offerId})
          .eq('id', needId);

      // Update accepted offer status
      await updateOfferStatus(offerId, OfferStatus.accepted);

      // Reject all other offers for this need
      await supabase
          .from('campus_need_offers')
          .update({'status': OfferStatus.rejected.toJson})
          .eq('need_id', needId)
          .neq('id', offerId);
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
          acceptedOfferId: need['accepted_offer_id'] as String?,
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
          acceptedOfferId: json['accepted_offer_id'] as String?,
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
          .from('campus_need_offers')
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
        return ShareHubOffer(
          id: json['id'] as String,
          needId: json['need_id'] as String,
          userId: json['user_id'] as String,
          userName: profile?['full_name'] ?? 'Unknown User',
          userUniversity: profile?['university'] ?? 'Unknown',
          productName: json['product_name'] as String? ?? '',
          productDescription: json['product_description'] as String? ?? '',
          productImages: List<String>.from(json['product_images'] ?? []),
          offerType: _parseOfferType(json['offer_type'] as String? ?? 'Sale'),
          price: json['price']?.toDouble(),
          message: json['message'] as String?,
          status: _parseOfferStatus(json['status'] as String? ?? 'pending'),
          createdAt: DateTime.parse(json['created_at'] as String),
          updatedAt: DateTime.parse(json['updated_at'] as String),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to get my offers: $e');
    }
  }

  // ============================================
  // HELPER METHODS
  // ============================================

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
          return RequestStatus.accepted;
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
        return RequestStatus.accepted;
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