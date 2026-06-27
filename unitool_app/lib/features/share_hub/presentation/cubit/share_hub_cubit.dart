import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_offer.dart';
import 'package:unitool_app/features/share_hub/domain/repositories/share_hub_repository.dart';

part 'share_hub_state.dart';

class ShareHubCubit extends Cubit<ShareHubState> {
  final ShareHubRepository repository;

  /// Expose repository for external access (e.g. updating request status after payment)
  ShareHubRepository get repo => repository;

  ShareHubCubit(this.repository) : super(const ShareHubState());

  // ============================================
  // REQUEST OPERATIONS
  // ============================================

  Future<void> getRequestById(String requestId) async {
    emit(state.copyWith(isLoading: true, error: null));
    try {
      final request = await repository.getRequestById(requestId);
      emit(state.copyWith(
        selectedRequest: request,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoading: false,
      ));
    }
  }

  Future<void> loadRequests({
    NeedPriority? priority,
    RequestStatus? status,
    bool refresh = true,
  }) async {
    if (refresh) {
      emit(state.copyWith(isLoading: true, error: null));
    }

    try {
      final requests = await repository.getRequests(
        priority: priority,
        status: status,
        limit: 20,
        offset: 0,
      );

      emit(state.copyWith(
        requests: requests,
        isLoading: false,
        hasReachedMax: requests.length < 20,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoading: false,
      ));
    }
  }

  Future<void> loadLikedRequests() async {
    try {
      final likedIds = await repository.getLikedRequestIds();
      emit(state.copyWith(likedRequests: likedIds));
    } catch (e) {
      // Silently fail - likes will be loaded on demand
    }
  }

  Future<void> loadMoreRequests() async {
    if (state.isLoadingMore || state.hasReachedMax) return;

    emit(state.copyWith(isLoadingMore: true));

    try {
      final newRequests = await repository.getRequests(
        limit: 20,
        offset: state.requests.length,
      );

      if (newRequests.isEmpty) {
        emit(state.copyWith(
          hasReachedMax: true,
          isLoadingMore: false,
        ));
      } else {
        emit(state.copyWith(
          requests: [...state.requests, ...newRequests],
          hasReachedMax: newRequests.length < 20,
          isLoadingMore: false,
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoadingMore: false,
      ));
    }
  }

  Future<void> createRequest({
    required String description,
    required NeedPriority priority,
    required String category,
  }) async {
    try {
      debugPrint('=== CUBIT: createRequest() ENTERED ===');
      debugPrint('Description: $description');
      debugPrint('Priority: $priority (${priority.displayName})');
      debugPrint('Category: $category');
      
      emit(state.copyWith(isCreating: true, error: null));

      final request = await repository.createRequest(
        description: description,
        priority: priority,
        category: category,
      );

      debugPrint('=== CUBIT: createRequest() SUCCESS ===');
      debugPrint('Created request ID: ${request.id}');
      
      emit(state.copyWith(
        requests: [request, ...state.requests],
        isCreating: false,
      ));
    } catch (e) {
      debugPrint('=== CUBIT: createRequest() FAILED ===');
      debugPrint('Error: $e');
      emit(state.copyWith(
        error: e.toString(),
        isCreating: false,
      ));
    }
  }

  Future<void> deleteRequest(String requestId) async {
    try {
      await repository.deleteRequest(requestId);

      final updatedRequests = state.requests.where((r) => r.id != requestId).toList();
      emit(state.copyWith(requests: updatedRequests));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  // ============================================
  // LIKE OPERATIONS
  // ============================================

  Future<void> toggleLike(String requestId) async {
    try {
      final requestIndex = state.requests.indexWhere((r) => r.id == requestId);
      if (requestIndex == -1) return;

      final request = state.requests[requestIndex];
      final hasLiked = state.likedRequests.contains(requestId);

      debugPrint('=== CUBIT: toggleLike() ===');
      debugPrint('Request ID: $requestId');
      debugPrint('Has liked: $hasLiked');
      debugPrint('Current likes count: ${request.likesCount}');

      if (hasLiked) {
        debugPrint('Action: UNLIKING');
        await repository.unlikeRequest(requestId);
        final updatedLikes = state.likedRequests.where((id) => id != requestId).toList();
        emit(state.copyWith(
          likedRequests: updatedLikes,
          requests: List.from(state.requests)
            ..[requestIndex] = request.copyWith(likesCount: request.likesCount - 1),
        ));
        debugPrint('Unliked successfully');
      } else {
        debugPrint('Action: LIKING');
        // Check if already liked in database before inserting
        final alreadyLikedInDb = await repository.hasLikedRequest(requestId);
        debugPrint('Already liked in DB: $alreadyLikedInDb');
        
        if (alreadyLikedInDb) {
          debugPrint('Already liked in database, skipping insert');
          // Just update local state
          emit(state.copyWith(
            likedRequests: [...state.likedRequests, requestId],
          ));
          return;
        }
        
        await repository.likeRequest(requestId);
        emit(state.copyWith(
          likedRequests: [...state.likedRequests, requestId],
          requests: List.from(state.requests)
            ..[requestIndex] = request.copyWith(likesCount: request.likesCount + 1),
        ));
        debugPrint('Liked successfully');
      }
    } catch (e) {
      debugPrint('=== CUBIT: toggleLike() ERROR ===');
      debugPrint('Error: $e');
      emit(state.copyWith(error: e.toString()));
    }
  }

  // ============================================
  // OFFER OPERATIONS
  // ============================================

  Future<void> loadOffers(String requestId) async {
    try {
      emit(state.copyWith(isLoadingOffers: true, error: null));

      final offers = await repository.getOffers(requestId);

      emit(state.copyWith(
        offers: offers,
        isLoadingOffers: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoadingOffers: false,
      ));
    }
  }

  Future<void> createOffer({
    required String needId,
    required String productName,
    required String productDescription,
    required OfferType offerType,
    double? price,
    String? message,
    List<String> productImages = const [],
  }) async {
    try {
      emit(state.copyWith(isCreatingOffer: true, error: null));

      final offer = await repository.createOffer(
        needId: needId,
        productName: productName,
        productDescription: productDescription,
        offerType: offerType,
        price: price,
        message: message,
        productImages: productImages,
      );

      emit(state.copyWith(
        offers: [offer, ...state.offers],
        isCreatingOffer: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isCreatingOffer: false,
      ));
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
      await repository.updateOffer(
        offerId: offerId,
        productName: productName,
        productDescription: productDescription,
        productImages: productImages,
        offerType: offerType,
        price: price,
        message: message,
      );

      // Update local state
      final updatedOffers = state.offers.map((offer) {
        if (offer.id == offerId) {
          return offer.copyWith(
            productName: productName ?? offer.productName,
            productDescription: productDescription ?? offer.productDescription,
            productImages: productImages ?? offer.productImages,
            offerType: offerType ?? offer.offerType,
            price: price ?? offer.price,
            message: message ?? offer.message,
          );
        }
        return offer;
      }).toList();

      emit(state.copyWith(offers: updatedOffers));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> updateOfferStatus(String offerId, OfferStatus status) async {
    try {
      await repository.updateOfferStatus(offerId, status);

      final updatedOffers = state.offers.map((offer) {
        if (offer.id == offerId) {
          return offer.copyWith(status: status);
        }
        return offer;
      }).toList();

      emit(state.copyWith(offers: updatedOffers));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> withdrawOffer(String offerId) async {
    try {
      await repository.withdrawOffer(offerId);

      final updatedOffers = state.offers.map((offer) {
        if (offer.id == offerId) {
          return offer.copyWith(status: OfferStatus.withdrawn);
        }
        return offer;
      }).toList();

      emit(state.copyWith(offers: updatedOffers));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> acceptOffer(String needId, String offerId) async {
    try {
      await repository.acceptOffer(needId, offerId);

      // Update need status
      final updatedRequests = state.requests.map((request) {
        if (request.id == needId) {
          return request.copyWith(
            status: RequestStatus.accepted,
            acceptedOfferId: offerId,
          );
        }
        return request;
      }).toList();

      // Update offers - mark accepted offer and reject others
      final updatedOffers = state.offers.map((offer) {
        if (offer.id == offerId) {
          return offer.copyWith(status: OfferStatus.accepted);
        } else if (offer.needId == needId && offer.status == OfferStatus.pending) {
          return offer.copyWith(status: OfferStatus.rejected);
        }
        return offer;
      }).toList();

      emit(state.copyWith(
        requests: updatedRequests,
        offers: updatedOffers,
      ));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  // ============================================
  // USER OPERATIONS
  // ============================================

  Future<void> loadMyRequests() async {
    try {
      emit(state.copyWith(isLoading: true, error: null));

      final requests = await repository.getMyRequests();

      emit(state.copyWith(
        requests: requests,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoading: false,
      ));
    }
  }

  Future<void> loadMyOffers() async {
    try {
      emit(state.copyWith(isLoadingOffers: true, error: null));

      final offers = await repository.getMyOffers();

      emit(state.copyWith(
        offers: offers,
        isLoadingOffers: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoadingOffers: false,
      ));
    }
  }

  // ============================================
  // SAVED NEEDS OPERATIONS
  // ============================================

  Future<void> loadSavedNeeds() async {
    try {
      emit(state.copyWith(isLoadingSavedNeeds: true, error: null));

      final savedNeeds = await repository.getSavedNeeds();

      emit(state.copyWith(
        savedNeeds: savedNeeds,
        isLoadingSavedNeeds: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoadingSavedNeeds: false,
      ));
    }
  }

  Future<void> saveNeed(String needId) async {
    try {
      await repository.saveNeed(needId);
      
      // Add to saved needs list if loaded
      ShareHubRequest? need;
      for (final request in state.requests) {
        if (request.id == needId) {
          need = request;
          break;
        }
      }
      
      if (need != null) {
        emit(state.copyWith(
          savedNeeds: [need, ...state.savedNeeds],
        ));
      }
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> unsaveNeed(String needId) async {
    try {
      await repository.unsaveNeed(needId);
      
      // Remove from saved needs list
      final updatedSavedNeeds = state.savedNeeds.where((r) => r.id != needId).toList();
      emit(state.copyWith(savedNeeds: updatedSavedNeeds));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  // ============================================
  // REPORT OPERATIONS
  // ============================================

  Future<void> reportNeed(String needId, String reason) async {
    try {
      await repository.reportNeed(needId, reason);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> reportOffer(String offerId, String reason) async {
    try {
      await repository.reportOffer(offerId, reason);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  // ============================================
  // UTILITY METHODS
  // ============================================

  void clearError() {
    emit(state.copyWith(error: null));
  }

  void clearSelection() {
    emit(state.copyWith(selectedRequest: null));
  }

  void selectRequest(ShareHubRequest request) {
    emit(state.copyWith(selectedRequest: request));
  }

  // ============================================
  // FILTER OPERATIONS
  // ============================================

  void setPriorityFilter(NeedPriority? priority) {
    debugPrint('=== CUBIT: setPriorityFilter ===');
    debugPrint('New priority filter: ${priority?.displayName ?? "All"}');
    
    // If selecting a filter, clear other filters to ensure only one is active
    if (priority != null) {
      emit(state.copyWith(
        selectedPriorityFilter: priority,
        selectedStatusFilter: null,
        selectedCategoryFilter: null,
      ));
    } else {
      emit(state.copyWith(selectedPriorityFilter: null));
    }
    // Reload requests with new filter
    _loadRequestsWithFilters();
  }

  void setStatusFilter(RequestStatus? status) {
    debugPrint('=== CUBIT: setStatusFilter ===');
    debugPrint('New status filter: ${status?.displayName ?? "All"}');
    
    // If selecting a filter, clear other filters to ensure only one is active
    if (status != null) {
      emit(state.copyWith(
        selectedStatusFilter: status,
        selectedPriorityFilter: null,
        selectedCategoryFilter: null,
      ));
    } else {
      emit(state.copyWith(selectedStatusFilter: null));
    }
    // Reload requests with new filter
    _loadRequestsWithFilters();
  }

  void setCategoryFilter(String? category) {
    debugPrint('=== CUBIT: setCategoryFilter ===');
    debugPrint('New category filter: ${category ?? "All"}');
    
    // If selecting a filter, clear other filters to ensure only one is active
    if (category != null && category.isNotEmpty) {
      emit(state.copyWith(
        selectedCategoryFilter: category,
        selectedPriorityFilter: null,
        selectedStatusFilter: null,
      ));
    } else {
      emit(state.copyWith(selectedCategoryFilter: null));
    }
    // Reload requests with new filter
    _loadRequestsWithFilters();
  }
  
  Future<void> _loadRequestsWithFilters() async {
    debugPrint('=== CUBIT: _loadRequestsWithFilters ===');
    debugPrint('Priority: ${state.selectedPriorityFilter?.displayName ?? "All"}');
    debugPrint('Status: ${state.selectedStatusFilter?.displayName ?? "All"}');
    debugPrint('Category: ${state.selectedCategoryFilter ?? "All"}');
    
    emit(state.copyWith(isLoading: true, error: null));
    
    try {
      final requests = await repository.getRequests(
        priority: state.selectedPriorityFilter,
        status: state.selectedStatusFilter,
        category: state.selectedCategoryFilter,
        limit: 20,
        offset: 0,
      );

      debugPrint('Loaded ${requests.length} requests');
      
      emit(state.copyWith(
        requests: requests,
        isLoading: false,
        hasReachedMax: requests.length < 20,
      ));
    } catch (e) {
      debugPrint('Error loading filtered requests: $e');
      emit(state.copyWith(
        error: e.toString(),
        isLoading: false,
      ));
    }
  }

  void clearFilters() {
    debugPrint('=== CUBIT: clearFilters ===');
    emit(state.copyWith(
      selectedPriorityFilter: null,
      selectedStatusFilter: null,
      selectedCategoryFilter: null,
    ));
    loadRequests();
  }

  List<String> getAvailableCategories() {
    return state.requests.map((r) => r.category).toSet().toList()..sort();
  }
}