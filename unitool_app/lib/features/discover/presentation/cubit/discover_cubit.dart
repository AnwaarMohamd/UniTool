import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/features/discover/domain/entities/discover_filters.dart';
import 'package:unitool_app/features/discover/domain/repositories/discover_repository.dart';

import 'discover_state.dart';

class DiscoverCubit extends Cubit<DiscoverState> {
  DiscoverCubit({required DiscoverRepository repository})
    : _repository = repository,
      super(const DiscoverInitial());

  final DiscoverRepository _repository;
  static const int _pageSize = 20;

  int _page = 0;
  DiscoverFilters _filters = const DiscoverFilters();

  Future<void> loadInitial() async {
    _page = 0;
    if (isClosed) return;
    emit(const DiscoverLoading());
    await _loadPage(replace: true);
  }

  Future<void> refresh() async {
    _page = 0;
    await _loadPage(replace: true);
  }

  Future<void> loadMore() async {
    final currentState = state;
    if (currentState is! DiscoverLoaded ||
        currentState.isLoadingMore ||
        !currentState.hasMore) {
      return;
    }

    if (isClosed) return;
    emit(currentState.copyWith(isLoadingMore: true));
    _page++;
    await _loadPage(replace: false);
  }

  Future<void> updateFilters(DiscoverFilters filters) async {
    _filters = filters;
    _page = 0;
    if (isClosed) return;
    emit(const DiscoverLoading());
    await _loadPage(replace: true);
  }

  Future<void> clearFilters() {
    return updateFilters(const DiscoverFilters());
  }

  Future<void> _loadPage({required bool replace}) async {
    try {
      final tools = await _repository.fetchTools(
        filters: _filters,
        page: _page,
        pageSize: _pageSize,
      );
      if (isClosed) return;
      final hasMore = tools.length == _pageSize;

      if (replace || state is! DiscoverLoaded) {
        emit(DiscoverLoaded(tools: tools, filters: _filters, hasMore: hasMore));
        return;
      }

      final currentState = state as DiscoverLoaded;
      if (isClosed) return;
      emit(
        currentState.copyWith(
          tools: [...currentState.tools, ...tools],
          filters: _filters,
          hasMore: hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(DiscoverError(error.toString().replaceFirst('Exception: ', '')));
    }
  }
}
