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
  final RequestType? selectedTypeFilter;
  final RequestStatus? selectedStatusFilter;
  final String? selectedCategoryFilter;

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
    this.selectedTypeFilter,
    this.selectedStatusFilter,
    this.selectedCategoryFilter,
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
    RequestType? selectedTypeFilter,
    RequestStatus? selectedStatusFilter,
    String? selectedCategoryFilter,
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
      selectedTypeFilter: selectedTypeFilter ?? this.selectedTypeFilter,
      selectedStatusFilter: selectedStatusFilter ?? this.selectedStatusFilter,
      selectedCategoryFilter: selectedCategoryFilter ?? this.selectedCategoryFilter,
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
        selectedTypeFilter,
        selectedStatusFilter,
        selectedCategoryFilter,
      ];
}