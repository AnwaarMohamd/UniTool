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
    NeedPriority? priority,
    RequestStatus? status,
    String? category,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      return await remoteDataSource.getRequests(
        priority: priority,
        status: status,
        category: category,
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
    required String description,
    required NeedPriority priority,
    required String category,
  }) async {
    try {
      return await remoteDataSource.createRequest(
        description: description,
        priority: priority,
        category: category,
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
    required String productName,
    required String productDescription,
    required OfferType offerType,
    double? price,
    String? message,
    List<String> productImages = const [],
  }) async {
    try {
      return await remoteDataSource.createOffer(
        needId: needId,
        productName: productName,
        productDescription: productDescription,
        offerType: offerType,
        price: price,
        message: message,
        productImages: productImages,
      );
    } catch (e) {
      throw Exception('Repository: Failed to create offer - $e');
    }
  }

  @override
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
      await remoteDataSource.updateOffer(
        offerId: offerId,
        productName: productName,
        productDescription: productDescription,
        productImages: productImages,
        offerType: offerType,
        price: price,
        message: message,
      );
    } catch (e) {
      throw Exception('Repository: Failed to update offer - $e');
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

  @override
  Future<void> acceptOffer(String needId, String offerId) async {
    try {
      await remoteDataSource.acceptOffer(needId, offerId);
    } catch (e) {
      throw Exception('Repository: Failed to accept offer - $e');
    }
  }

  // ============================================
  // SAVED NEEDS OPERATIONS
  // ============================================

  @override
  Future<void> saveNeed(String needId) async {
    try {
      await remoteDataSource.saveNeed(needId);
    } catch (e) {
      throw Exception('Repository: Failed to save need - $e');
    }
  }

  @override
  Future<void> unsaveNeed(String needId) async {
    try {
      await remoteDataSource.unsaveNeed(needId);
    } catch (e) {
      throw Exception('Repository: Failed to unsave need - $e');
    }
  }

  @override
  Future<List<ShareHubRequest>> getSavedNeeds() async {
    try {
      return await remoteDataSource.getSavedNeeds();
    } catch (e) {
      throw Exception('Repository: Failed to get saved needs - $e');
    }
  }

  @override
  Future<bool> isNeedSaved(String needId) async {
    try {
      return await remoteDataSource.isNeedSaved(needId);
    } catch (e) {
      return false;
    }
  }

  // ============================================
  // REPORT OPERATIONS
  // ============================================

  @override
  Future<void> reportNeed(String needId, String reason) async {
    try {
      await remoteDataSource.reportNeed(needId, reason);
    } catch (e) {
      throw Exception('Repository: Failed to report need - $e');
    }
  }

  @override
  Future<void> reportOffer(String offerId, String reason) async {
    try {
      await remoteDataSource.reportOffer(offerId, reason);
    } catch (e) {
      throw Exception('Repository: Failed to report offer - $e');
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