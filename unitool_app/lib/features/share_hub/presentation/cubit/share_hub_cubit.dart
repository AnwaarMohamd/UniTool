import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_request.dart';
import 'package:unitool_app/features/share_hub/domain/entities/share_hub_offer.dart';
import 'package:unitool_app/features/share_hub/domain/repositories/share_hub_repository.dart';

part 'share_hub_state.dart';

class ShareHubCubit extends Cubit<ShareHubState> {
  final ShareHubRepository repository;

  ShareHubCubit(this.repository) : super(const ShareHubState());

  // ============================================
  // REQUEST OPERATIONS
  // ============================================

  Future<void> loadRequests({
    RequestType? type,
    RequestStatus? status,
    bool refresh = true,
  }) async {
    if (refresh) {
      emit(state.copyWith(isLoading: true, error: null));
    }

    try {
      final requests = await repository.getRequests(
        type: type,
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
      debugPrint('=== CUBIT: createRequest() ENTERED ===');
      debugPrint('Title: $title');
      debugPrint('Description: $description');
      debugPrint('RequestType: $requestType (${requestType.displayName})');
      debugPrint('BudgetType: $budgetType (${budgetType.displayName})');
      debugPrint('Urgency: $urgency (${urgency.displayName})');
      debugPrint('Category: $category');
      debugPrint('Images: $images');
      debugPrint('Location: $location');
      
      emit(state.copyWith(isCreating: true, error: null));

      final request = await repository.createRequest(
        title: title,
        description: description,
        requestType: requestType,
        budgetType: budgetType,
        urgency: urgency,
        category: category,
        images: images,
        location: location,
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
    required String message,
    double? proposedPrice,
    String? proposedDuration,
  }) async {
    try {
      emit(state.copyWith(isCreatingOffer: true, error: null));

      final offer = await repository.createOffer(
        needId: needId,
        message: message,
        proposedPrice: proposedPrice,
        proposedDuration: proposedDuration,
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

  void setTypeFilter(RequestType? type) {
    emit(state.copyWith(selectedTypeFilter: type));
    _applyFilters();
  }

  void setStatusFilter(RequestStatus? status) {
    emit(state.copyWith(selectedStatusFilter: status));
    _applyFilters();
  }

  void setCategoryFilter(String? category) {
    emit(state.copyWith(selectedCategoryFilter: category));
    _applyFilters();
  }

  void clearFilters() {
    emit(state.copyWith(
      selectedTypeFilter: null,
      selectedStatusFilter: null,
      selectedCategoryFilter: null,
    ));
    loadRequests();
  }

  Future<void> _applyFilters() async {
    final type = state.selectedTypeFilter;
    final status = state.selectedStatusFilter;
    final category = state.selectedCategoryFilter;

    // If no filters are selected, load all requests
    if (type == null && status == null && (category == null || category.isEmpty)) {
      await loadRequests();
      return;
    }

    emit(state.copyWith(isLoading: true, error: null));

    try {
      // Start with type filter if selected
      List<ShareHubRequest> filteredRequests;
      if (type != null) {
        filteredRequests = await repository.getRequests(type: type, limit: 100);
      } else {
        filteredRequests = await repository.getRequests(limit: 100);
      }

      // Apply status filter
      if (status != null) {
        filteredRequests = filteredRequests.where((r) => r.status == status).toList();
      }

      // Apply category filter
      if (category != null && category.isNotEmpty) {
        filteredRequests = filteredRequests.where((r) => r.category == category).toList();
      }

      emit(state.copyWith(
        requests: filteredRequests,
        isLoading: false,
        hasReachedMax: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        error: e.toString(),
        isLoading: false,
      ));
    }
  }

  List<String> getAvailableCategories() {
    return state.requests.map((r) => r.category).toSet().toList()..sort();
  }
}
