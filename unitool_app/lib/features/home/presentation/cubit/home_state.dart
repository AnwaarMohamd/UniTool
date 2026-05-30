import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

abstract class HomeState {
  const HomeState();
}

class HomeInitial extends HomeState {}
class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  final List<ToolModel> allTools;
  final List<ToolModel> filteredTools;
  final String selectedCategory;
  final String searchQuery;
  final List<String> favoriteToolIds; // لحفظ الـ IDs للأدوات المفضلة
  final String userFaculty; // الكلية الخاصة باليوزر الحالي
final List<String> categories;
  const HomeLoaded({
    required this.allTools,
    required this.filteredTools,
    required this.selectedCategory,
    this.searchQuery = '',
    required this.favoriteToolIds,
    required this.userFaculty,
    required this.categories,
  });

  HomeLoaded copyWith({
    List<ToolModel>? allTools,
    List<ToolModel>? filteredTools,
    String? selectedCategory,
    String? searchQuery,
    List<String>? favoriteToolIds,
    String? userFaculty,
    List<String>? categories,
  }) {
    return HomeLoaded(
      allTools: allTools ?? this.allTools,
      filteredTools: filteredTools ?? this.filteredTools,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      favoriteToolIds: favoriteToolIds ?? this.favoriteToolIds,
      userFaculty: userFaculty ?? this.userFaculty,
      categories: categories ?? this.categories,
    );
  }
}

class HomeError extends HomeState {
  final String message;
  const HomeError(this.message);
}