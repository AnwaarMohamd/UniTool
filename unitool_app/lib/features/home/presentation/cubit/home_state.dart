import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

abstract class HomeState {
  const HomeState();
}

class HomeInitial extends HomeState {}

class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  const HomeLoaded({
    required this.allTools,
    required this.filteredTools,
    required this.rentalTools,
    required this.saleTools,
    required this.selectedCategories,
    required this.selectedConditions,
    required this.selectedListingTypes,
    required this.selectedStatuses,
    required this.userFaculty,
    required this.categories,
    this.searchQuery = '',
  });

  final List<ToolModel> allTools;
  final List<ToolModel> filteredTools;
  final List<ToolModel> rentalTools;
  final List<ToolModel> saleTools;
  final Set<String> selectedCategories;
  final Set<String> selectedConditions;
  final Set<String> selectedListingTypes;
  final Set<String> selectedStatuses;
  final String searchQuery;
  final String userFaculty;
  final List<String> categories;

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty ||
        selectedCategories.isNotEmpty ||
        selectedConditions.isNotEmpty ||
        selectedListingTypes.isNotEmpty ||
        selectedStatuses.isNotEmpty;
  }

  HomeLoaded copyWith({
    List<ToolModel>? allTools,
    List<ToolModel>? filteredTools,
    List<ToolModel>? rentalTools,
    List<ToolModel>? saleTools,
    Set<String>? selectedCategories,
    Set<String>? selectedConditions,
    Set<String>? selectedListingTypes,
    Set<String>? selectedStatuses,
    String? searchQuery,
    String? userFaculty,
    List<String>? categories,
  }) {
    return HomeLoaded(
      allTools: allTools ?? this.allTools,
      filteredTools: filteredTools ?? this.filteredTools,
      rentalTools: rentalTools ?? this.rentalTools,
      saleTools: saleTools ?? this.saleTools,
      selectedCategories: selectedCategories ?? this.selectedCategories,
      selectedConditions: selectedConditions ?? this.selectedConditions,
      selectedListingTypes:
          selectedListingTypes ?? this.selectedListingTypes,
      selectedStatuses: selectedStatuses ?? this.selectedStatuses,
      searchQuery: searchQuery ?? this.searchQuery,
      userFaculty: userFaculty ?? this.userFaculty,
      categories: categories ?? this.categories,
    );
  }
}

class HomeError extends HomeState {
  const HomeError(this.message);

  final String message;
}
