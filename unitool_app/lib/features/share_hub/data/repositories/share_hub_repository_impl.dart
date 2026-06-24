import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_offer.dart';
import 'package:unitool_app/features/share_hub/domain/repositories/share_hub_repository.dart';
import 'package:unitool_app/features/share_hub/data/datasources/share_hub_remote_datasource.dart';

class ShareHubRepositoryImpl implements ShareHubRepository {
  final ShareHubRemoteDataSource remoteDataSource;

  ShareHubRepositoryImpl(this.remoteDataSource);

  // ============================================
  // REQUEST OPERATIONS
  // ============================================

  @override
  Future<List<ShareHubRequest>> getRequests({
    RequestType? type,
    RequestStatus? status,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      return await remoteDataSource.getRequests(
        type: type,
        status: status,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      throw Exception('Repository: Failed to get requests - $e');
    }
  }

  @override
  Future<ShareHubRequest> getRequestById(String requestId) async {
    try {
      return await remoteDataSource.getRequestById(requestId);
    } catch (e) {
      throw Exception('Repository: Failed to get request - $e');
    }
  }

  @override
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
      return await remoteDataSource.createRequest(
        title: title,
        description: description,
        requestType: requestType,
        budgetType: budgetType,
        urgency: urgency,
        category: category,
        images: images,
        location: location,
      );
    } catch (e) {
      throw Exception('Repository: Failed to create request - $e');
    }
  }

  @override
  Future<void> updateRequest(String requestId, Map<String, dynamic> updates) async {
    try {
      await remoteDataSource.updateRequest(requestId, updates);
    } catch (e) {
      throw Exception('Repository: Failed to update request - $e');
    }
  }

  @override
  Future<void> deleteRequest(String requestId) async {
    try {
      await remoteDataSource.deleteRequest(requestId);
    } catch (e) {
      throw Exception('Repository: Failed to delete request - $e');
    }
  }

  // ============================================
  // LIKE OPERATIONS
  // ============================================

  @override
  Future<void> likeRequest(String requestId) async {
    try {
      await remoteDataSource.likeRequest(requestId);
    } catch (e) {
      throw Exception('Repository: Failed to like request - $e');
    }
  }

  @override
  Future<void> unlikeRequest(String requestId) async {
    try {
      await remoteDataSource.unlikeRequest(requestId);
    } catch (e) {
      throw Exception('Repository: Failed to unlike request - $e');
    }
  }

  @override
  Future<bool> hasLikedRequest(String requestId) async {
    try {
      return await remoteDataSource.hasLikedRequest(requestId);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<List<String>> getLikedRequestIds() async {
    try {
      return await remoteDataSource.getLikedRequestIds();
    } catch (e) {
      return [];
    }
  }

  // ============================================
  // OFFER OPERATIONS
  // ============================================

  @override
  Future<List<ShareHubOffer>> getOffers(String requestId) async {
    try {
      return await remoteDataSource.getOffers(requestId);
    } catch (e) {
      throw Exception('Repository: Failed to get offers - $e');
    }
  }

  @override
  Future<ShareHubOffer> createOffer({
    required String needId,
    required String message,
    double? proposedPrice,
    String? proposedDuration,
  }) async {
    try {
      return await remoteDataSource.createOffer(
        needId: needId,
        message: message,
        proposedPrice: proposedPrice,
        proposedDuration: proposedDuration,
      );
    } catch (e) {
      throw Exception('Repository: Failed to create offer - $e');
    }
  }

  @override
  Future<void> updateOfferStatus(String offerId, OfferStatus status) async {
    try {
      await remoteDataSource.updateOfferStatus(offerId, status);
    } catch (e) {
      throw Exception('Repository: Failed to update offer status - $e');
    }
  }

  @override
  Future<void> withdrawOffer(String offerId) async {
    try {
      await remoteDataSource.withdrawOffer(offerId);
    } catch (e) {
      throw Exception('Repository: Failed to withdraw offer - $e');
    }
  }

  // ============================================
  // USER OPERATIONS
  // ============================================

  @override
  Future<List<ShareHubRequest>> getMyRequests() async {
    try {
      return await remoteDataSource.getMyRequests();
    } catch (e) {
      throw Exception('Repository: Failed to get my requests - $e');
    }
  }

  @override
  Future<List<ShareHubOffer>> getMyOffers() async {
    try {
      return await remoteDataSource.getMyOffers();
    } catch (e) {
      throw Exception('Repository: Failed to get my offers - $e');
    }
  }
}