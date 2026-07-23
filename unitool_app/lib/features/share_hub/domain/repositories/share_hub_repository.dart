import '../entities/share_hub_request.dart';
import '../entities/share_hub_offer.dart';

abstract class ShareHubRepository {
  // Request operations
  Future<List<ShareHubRequest>> getRequests({
    NeedPriority? priority,
    RequestStatus? status,
    String? category,
    int limit = 20,
    int offset = 0,
  });

  Future<ShareHubRequest> getRequestById(String requestId);

  Future<ShareHubRequest> createRequest({
    required String description,
    required NeedPriority priority,
    required String category,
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
    required OfferType offerType,
    double? price,
    String? rentalPeriod,
    String? imagePath,
  });

  Future<void> updateOffer({
    required String offerId,
    String? message,
    String? imagePath,
    OfferType? offerType,
    double? price,
    String? rentalPeriod,
  });

  Future<void> updateOfferStatus(
    String offerId,
    OfferStatus status, {
    String? rejectionReason,
  });

  Future<void> withdrawOffer(String offerId);

  // Accept offer workflow
  Future<void> acceptOffer(String needId, String offerId);

  // Saved needs operations
  Future<void> saveNeed(String needId);
  Future<void> unsaveNeed(String needId);
  Future<List<ShareHubRequest>> getSavedNeeds();
  Future<bool> isNeedSaved(String needId);

  // Report operations
  Future<void> reportNeed(String needId, String reason);
  Future<void> reportOffer(String offerId, String reason);

  // User operations
  Future<List<ShareHubRequest>> getMyRequests();
  Future<List<ShareHubOffer>> getMyOffers();
}
