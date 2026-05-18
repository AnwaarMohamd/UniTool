// lib/features/home/presentation/cubit/home_state.dart

import 'package:unitool_app/features/tools/data/models/tool_model.dart';

abstract class HomeState {
  const HomeState();
}

class HomeInitial extends HomeState {}
class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  final List<ToolModel> allTools;
  final List<ToolModel> filteredTools;
  final String selectedCategory;

  const HomeLoaded({
    required this.allTools,
    required this.filteredTools,
    required this.selectedCategory,
  });
}

class HomeError extends HomeState {
  final String message;
  const HomeError(this.message);
}