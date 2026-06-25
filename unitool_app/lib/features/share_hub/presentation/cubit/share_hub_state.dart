part of 'share_hub_cubit.dart';

class ShareHubState extends Equatable {
  final List<ShareHubRequest> requests;
  final List<ShareHubOffer> offers;
  final List<String> likedRequests;
  final ShareHubRequest? selectedRequest;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isLoadingOffers;
  final bool isCreating;
  final bool isCreatingOffer;
  final bool hasReachedMax;
  final String? error;
  final NeedPriority? selectedPriorityFilter;
  final RequestStatus? selectedStatusFilter;
  final String? selectedCategoryFilter;
  final List<ShareHubRequest> savedNeeds;
  final bool isLoadingSavedNeeds;
  final bool isProcessingPayment;

  const ShareHubState({
    this.requests = const [],
    this.offers = const [],
    this.likedRequests = const [],
    this.selectedRequest,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isLoadingOffers = false,
    this.isCreating = false,
    this.isCreatingOffer = false,
    this.hasReachedMax = false,
    this.error,
    this.selectedPriorityFilter,
    this.selectedStatusFilter,
    this.selectedCategoryFilter,
    this.savedNeeds = const [],
    this.isLoadingSavedNeeds = false,
    this.isProcessingPayment = false,
  });

  ShareHubState copyWith({
    List<ShareHubRequest>? requests,
    List<ShareHubOffer>? offers,
    List<String>? likedRequests,
    ShareHubRequest? selectedRequest,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isLoadingOffers,
    bool? isCreating,
    bool? isCreatingOffer,
    bool? hasReachedMax,
    String? error,
    NeedPriority? selectedPriorityFilter,
    RequestStatus? selectedStatusFilter,
    String? selectedCategoryFilter,
    List<ShareHubRequest>? savedNeeds,
    bool? isLoadingSavedNeeds,
    bool? isProcessingPayment,
  }) {
    return ShareHubState(
      requests: requests ?? this.requests,
      offers: offers ?? this.offers,
      likedRequests: likedRequests ?? this.likedRequests,
      selectedRequest: selectedRequest ?? this.selectedRequest,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLoadingOffers: isLoadingOffers ?? this.isLoadingOffers,
      isCreating: isCreating ?? this.isCreating,
      isCreatingOffer: isCreatingOffer ?? this.isCreatingOffer,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      error: error ?? this.error,
      selectedPriorityFilter: selectedPriorityFilter ?? this.selectedPriorityFilter,
      selectedStatusFilter: selectedStatusFilter ?? this.selectedStatusFilter,
      selectedCategoryFilter: selectedCategoryFilter ?? this.selectedCategoryFilter,
      savedNeeds: savedNeeds ?? this.savedNeeds,
      isLoadingSavedNeeds: isLoadingSavedNeeds ?? this.isLoadingSavedNeeds,
      isProcessingPayment: isProcessingPayment ?? this.isProcessingPayment,
    );
  }

  @override
  List<Object?> get props => [
        requests,
        offers,
        likedRequests,
        selectedRequest,
        isLoading,
        isLoadingMore,
        isLoadingOffers,
        isCreating,
        isCreatingOffer,
        hasReachedMax,
        error,
        selectedPriorityFilter,
        selectedStatusFilter,
        selectedCategoryFilter,
        savedNeeds,
        isLoadingSavedNeeds,
        isProcessingPayment,
      ];
}