// lib/features/home/presentation/cubit/home_cubit.dart

import 'package:bloc/bloc.dart';
import 'package:unitool_app/features/home/data/repos/home_repository.dart';
import 'package:unitool_app/features/tools/data/models/tool_model.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final HomeRepository _repository;
  List<ToolModel> _cachedTools = [];

  HomeCubit(this._repository) : super(HomeInitial());

  /// جلب البيانات لأول مرة
  Future<void> loadHomeContent() async {
    emit(HomeLoading());
    try {
      _cachedTools = await _repository.fetchHomeTools();
      emit(
        HomeLoaded(
          allTools: _cachedTools,
          filteredTools: _cachedTools,
          selectedCategory: "All",
        ),
      );
    } catch (e) {
      emit(HomeError(e.toString()));
    }
  }

  /// تصفية الأدوات حسب الفئة المحددة
  void filterByCategory(String category) {
    if (state is HomeLoaded) {
      final List<ToolModel> filtered = category == "All"
          ? _cachedTools
          : _cachedTools.where((tool) => tool.category == category).toList();

      emit(
        HomeLoaded(
          allTools: _cachedTools,
          filteredTools: filtered,
          selectedCategory: category,
        ),
      );
    }
  }
}
