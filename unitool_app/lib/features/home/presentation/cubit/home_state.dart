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
    required this.selectedCategory,
    required this.userFaculty,
    required this.categories,
    this.searchQuery = '',
  });

  final List<ToolModel> allTools;
  final List<ToolModel> filteredTools;
  final List<ToolModel> rentalTools;
  final List<ToolModel> saleTools;
  final String selectedCategory;
  final String searchQuery;
  final String userFaculty;
  final List<String> categories;

  HomeLoaded copyWith({
    List<ToolModel>? allTools,
    List<ToolModel>? filteredTools,
    List<ToolModel>? rentalTools,
    List<ToolModel>? saleTools,
    String? selectedCategory,
    String? searchQuery,
    String? userFaculty,
    List<String>? categories,
  }) {
    return HomeLoaded(
      allTools: allTools ?? this.allTools,
      filteredTools: filteredTools ?? this.filteredTools,
      rentalTools: rentalTools ?? this.rentalTools,
      saleTools: saleTools ?? this.saleTools,
      selectedCategory: selectedCategory ?? this.selectedCategory,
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
