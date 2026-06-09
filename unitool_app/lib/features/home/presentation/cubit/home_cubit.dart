import 'package:bloc/bloc.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/data/repos/home_repository.dart';

import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository) : super(HomeInitial());

  final HomeRepository _repository;
  List<ToolModel> _cachedTools = [];
  String _userFaculty = 'Engineering';

  List<String> getCategories() {
    final categories =
        _cachedTools.map((tool) => tool.category).toSet().toList()..sort();
    return ['All', ...categories];
  }

  Future<void> loadHomeContent() async {
    if (isClosed) return;
    emit(HomeLoading());

    try {
      _userFaculty = await _repository.fetchUserFaculty();
      if (isClosed) return;

      _cachedTools = await _repository.fetchHomeTools();
      if (isClosed) return;

      emit(
        HomeLoaded(
          allTools: _cachedTools,
          filteredTools: _cachedTools,
          rentalTools: _cachedTools.where((tool) => tool.isForRent).toList(),
          saleTools: _cachedTools.where((tool) => tool.isForSale).toList(),
          selectedCategory: 'All',
          userFaculty: _userFaculty,
          searchQuery: '',
          categories: getCategories(),
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(HomeError(error.toString()));
    }
  }

  void updateFilters({String? category, String? searchTxt}) {
    final currentState = state;
    if (currentState is! HomeLoaded) return;

    final targetCategory = category ?? currentState.selectedCategory;
    final targetSearch = searchTxt ?? currentState.searchQuery;

    var filtered = _cachedTools;

    if (targetCategory != 'All') {
      filtered = filtered
          .where(
            (tool) =>
                tool.category.toLowerCase() == targetCategory.toLowerCase(),
          )
          .toList();
    }

    if (targetSearch.isNotEmpty) {
      final query = targetSearch.toLowerCase();
      filtered = filtered
          .where(
            (tool) =>
                tool.title.toLowerCase().contains(query) ||
                tool.description.toLowerCase().contains(query),
          )
          .toList();
    }

    if (isClosed) return;
    emit(
      currentState.copyWith(
        filteredTools: filtered,
        rentalTools: filtered.where((tool) => tool.isForRent).toList(),
        saleTools: filtered.where((tool) => tool.isForSale).toList(),
        selectedCategory: targetCategory,
        searchQuery: targetSearch,
      ),
    );
  }
}
