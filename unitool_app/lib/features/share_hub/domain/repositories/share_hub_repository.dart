import '../entities/share_hub_request.dart';
import '../entities/share_hub_offer.dart';

abstract class ShareHubRepository {
  // Request operations
  Future<List<ShareHubRequest>> getRequests({
    RequestType? type,
    RequestStatus? status,
    int limit = 20,
    int offset = 0,
  });
  
  Future<ShareHubRequest> getRequestById(String requestId);
  
  Future<ShareHubRequest> createRequest({
    required String title,
    required String description,
    required RequestType requestType,
    required BudgetType budgetType,
    required UrgencyLevel urgency,
    required String category,
    List<String> images = const [],
    String? location,
  });
  
  Future<void> updateRequest(String requestId, Map<String, dynamic> updates);
  
  Future<void> deleteRequest(String requestId);
  
  // Like operations
  Future<void> likeRequest(String requestId);
  Future<void> unlikeRequest(String requestId);
  Future<bool> hasLikedRequest(String requestId);
  Future<List<String>> getLikedRequestIds();
  
  // Offer operations
  Future<List<ShareHubOffer>> getOffers(String requestId);
  
  Future<ShareHubOffer> createOffer({
    required String needId,
    required String message,
    double? proposedPrice,
    String? proposedDuration,
  });
  
  Future<void> updateOfferStatus(String offerId, OfferStatus status);
  
  Future<void> withdrawOffer(String offerId);
  
  // User operations
  Future<List<ShareHubRequest>> getMyRequests();
  Future<List<ShareHubOffer>> getMyOffers();
}