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
    RequestType? type,
    RequestStatus? status,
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
      if (type != null) {
        query = query.eq('request_type', type.displayName);
      }

      if (status != null) {
        query = query.eq('status', status.displayName);
      }

      // Apply ordering and pagination
      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return response.map((json) {
        debugPrint('REQUEST JSON => $json');
        final profile = json['profiles'];
        
        // Safely parse ENUM fields with fallbacks
        final requestType = _safeParseRequestType(json['request_type']);
        final budgetType = _safeParseBudgetType(json['budget_type']);
        final urgency = _safeParseUrgency(json['urgency']);
        final requestStatus = _safeParseRequestStatus(json['status']);
        
        return ShareHubRequest(
          id: json['id']?.toString() ?? '',
          userId: json['user_id']?.toString() ?? '',
          userName: profile?['full_name']?.toString() ?? 'Unknown User',
          userUniversity: profile?['university']?.toString() ?? 'Unknown',
          title: json['title']?.toString() ?? '',
          description: json['description']?.toString() ?? '',
          requestType: requestType,
          budgetType: budgetType,
          urgency: urgency,
          category: json['category']?.toString() ?? 'Other',
          images: List<String>.from(json['images'] ?? []),
          location: json['location']?.toString(),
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
        title: response['title'] as String,
        description: response['description'] as String,
        requestType: _parseRequestType(response['request_type'] as String? ?? 'Need Help'),
        budgetType: _parseBudgetType(response['budget_type'] as String? ?? 'Free'),
        urgency: _parseUrgency(response['urgency'] as String? ?? 'Normal'),
        category: response['category'] as String? ?? 'Other',
        images: List<String>.from(response['images'] ?? []),
        location: response['location'] as String?,
        likesCount: response['likes_count'] ?? 0,
        offersCount: response['offers_count'] ?? 0,
        status: _parseRequestStatus(response['status'] as String? ?? 'Open'),
        acceptedOfferId: response['accepted_offer_id'] as String?,
        createdAt: DateTime.parse(response['created_at'] as String),
        updatedAt: DateTime.parse(response['updated_at'] as String),
      );
    } catch (e) {
      throw Exception('Failed to get request: $e');
    }
  }

  Future<ShareHubRequest> createRequest({
    required String title,
    required String description,
    required RequestType requestType,
    required BudgetType budgetType,
    required UrgencyLevel urgency,
    required String category,
    List<String> images = const [],
    String? location,
  }) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final insertPayload = {
        'user_id': _currentUserId,
        'title': title,
        'description': description,
        'request_type': requestType.displayName,
        'budget_type': budgetType.displayName,
        'urgency': urgency.displayName,
        'category': category,
        'images': images,
        'location': location,
        'status': RequestStatus.open.displayName,
        'likes_count': 0,
        'offers_count': 0,
      };
      
      debugPrint('=== DATASOURCE: createRequest() ===');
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
        title: response['title'] as String,
        description: response['description'] as String,
        requestType: _parseRequestType(response['request_type'] as String? ?? 'Need Help'),
        budgetType: _parseBudgetType(response['budget_type'] as String? ?? 'Free'),
        urgency: _parseUrgency(response['urgency'] as String? ?? 'Normal'),
        category: response['category'] as String? ?? 'Other',
        images: List<String>.from(response['images'] ?? []),
        location: response['location'] as String?,
        likesCount: response['likes_count'] ?? 0,
        offersCount: response['offers_count'] ?? 0,
        status: _parseRequestStatus(response['status'] as String? ?? 'Open'),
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
          message: json['message'] as String,
          status: _parseOfferStatus(json['status'] as String? ?? 'pending'),
          proposedPrice: json['proposed_price']?.toDouble(),
          proposedDuration: json['proposed_duration'] as String?,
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
    required String message,
    double? proposedPrice,
    String? proposedDuration,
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
            'message': message,
            'proposed_price': proposedPrice,
            'proposed_duration': proposedDuration,
            'status': 'pending',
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
        message: response['message'] as String,
        status: _parseOfferStatus(response['status'] as String),
        proposedPrice: response['proposed_price']?.toDouble(),
        proposedDuration: response['proposed_duration'] as String?,
        createdAt: DateTime.parse(response['created_at'] as String),
        updatedAt: DateTime.parse(response['updated_at'] as String),
      );
    } catch (e) {
      throw Exception('Failed to create offer: $e');
    }
  }

  Future<void> updateOfferStatus(String offerId, OfferStatus status) async {
    try {
      await supabase
          .from('campus_need_offers')
          .update({'status': status.displayName.toLowerCase()})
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
          title: json['title'] as String,
          description: json['description'] as String,
          requestType: _parseRequestType(json['request_type'] as String? ?? 'Need Help'),
          budgetType: _parseBudgetType(json['budget_type'] as String? ?? 'Free'),
          urgency: _parseUrgency(json['urgency'] as String? ?? 'Normal'),
          category: json['category'] as String? ?? 'Other',
          images: List<String>.from(json['images'] ?? []),
          location: json['location'] as String?,
          likesCount: json['likes_count'] ?? 0,
          offersCount: json['offers_count'] ?? 0,
          status: _parseRequestStatus(json['status'] as String? ?? 'Open'),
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
          message: json['message'] as String,
          status: _parseOfferStatus(json['status'] as String? ?? 'pending'),
          proposedPrice: json['proposed_price']?.toDouble(),
          proposedDuration: json['proposed_duration'] as String?,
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

  RequestType _safeParseRequestType(dynamic value) {
    try {
      if (value == null) return RequestType.needHelp;
      final str = value.toString().toLowerCase();
      switch (str) {
        case 'borrow':
          return RequestType.borrow;
        case 'rent':
          return RequestType.rent;
        case 'buy':
          return RequestType.buy;
        case 'need help':
          return RequestType.needHelp;
        default:
          return RequestType.needHelp;
      }
    } catch (e) {
      return RequestType.needHelp;
    }
  }

  BudgetType _safeParseBudgetType(dynamic value) {
    try {
      if (value == null) return BudgetType.free;
      final str = value.toString().toLowerCase();
      switch (str) {
        case 'free':
          return BudgetType.free;
        case 'monetary':
          return BudgetType.monetary;
        case 'barter':
          return BudgetType.barter;
        default:
          return BudgetType.free;
      }
    } catch (e) {
      return BudgetType.free;
    }
  }

  UrgencyLevel _safeParseUrgency(dynamic value) {
    try {
      if (value == null) return UrgencyLevel.normal;
      final str = value.toString().toLowerCase();
      switch (str) {
        case 'normal':
          return UrgencyLevel.normal;
        case 'urgent':
          return UrgencyLevel.urgent;
        case 'very urgent':
          return UrgencyLevel.veryUrgent;
        default:
          return UrgencyLevel.normal;
      }
    } catch (e) {
      return UrgencyLevel.normal;
    }
  }

  RequestStatus _safeParseRequestStatus(dynamic value) {
    try {
      if (value == null) return RequestStatus.open;
      final str = value.toString().toLowerCase();
      switch (str) {
        case 'open':
          return RequestStatus.open;
        case 'in progress':
          return RequestStatus.inProgress;
        case 'resolved':
          return RequestStatus.resolved;
        case 'closed':
          return RequestStatus.closed;
        default:
          return RequestStatus.open;
      }
    } catch (e) {
      return RequestStatus.open;
    }
  }

  // Keep old methods for backward compatibility
  RequestType _parseRequestType(String value) => _safeParseRequestType(value);
  BudgetType _parseBudgetType(String value) => _safeParseBudgetType(value);
  UrgencyLevel _parseUrgency(String value) => _safeParseUrgency(value);
  RequestStatus _parseRequestStatus(String value) => _safeParseRequestStatus(value);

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