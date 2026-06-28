part of 'share_hub_cubit.dart';

const Object _unset = Object();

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
  final List<String> availableCategories;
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
    this.availableCategories = const [],
    this.savedNeeds = const [],
    this.isLoadingSavedNeeds = false,
    this.isProcessingPayment = false,
  });

  ShareHubState copyWith({
    List<ShareHubRequest>? requests,
    List<ShareHubOffer>? offers,
    List<String>? likedRequests,
    Object? selectedRequest = _unset,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isLoadingOffers,
    bool? isCreating,
    bool? isCreatingOffer,
    bool? hasReachedMax,
    Object? error = _unset,
    Object? selectedPriorityFilter = _unset,
    Object? selectedStatusFilter = _unset,
    Object? selectedCategoryFilter = _unset,
    List<String>? availableCategories,
    List<ShareHubRequest>? savedNeeds,
    bool? isLoadingSavedNeeds,
    bool? isProcessingPayment,
  }) {
    return ShareHubState(
      requests: requests ?? this.requests,
      offers: offers ?? this.offers,
      likedRequests: likedRequests ?? this.likedRequests,
      selectedRequest: selectedRequest == _unset
          ? this.selectedRequest
          : selectedRequest as ShareHubRequest?,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLoadingOffers: isLoadingOffers ?? this.isLoadingOffers,
      isCreating: isCreating ?? this.isCreating,
      isCreatingOffer: isCreatingOffer ?? this.isCreatingOffer,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      error: error == _unset ? this.error : error as String?,
      selectedPriorityFilter: selectedPriorityFilter == _unset
          ? this.selectedPriorityFilter
          : selectedPriorityFilter as NeedPriority?,
      selectedStatusFilter: selectedStatusFilter == _unset
          ? this.selectedStatusFilter
          : selectedStatusFilter as RequestStatus?,
      selectedCategoryFilter: selectedCategoryFilter == _unset
          ? this.selectedCategoryFilter
          : selectedCategoryFilter as String?,
      availableCategories: availableCategories ?? this.availableCategories,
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
        availableCategories,
        savedNeeds,
    isLoadingSavedNeeds,
    isProcessingPayment,
  ];
}
