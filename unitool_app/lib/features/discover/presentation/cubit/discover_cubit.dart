import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/discover/domain/entities/discover_filters.dart';
import 'package:unitool_app/features/discover/domain/repositories/discover_repository.dart';

import 'discover_state.dart';

class DiscoverCubit extends Cubit<DiscoverState> {
  DiscoverCubit({required DiscoverRepository repository})
    : _repository = repository,
      super(const DiscoverInitial()) {
    _watchItemAvailability();
  }

  final DiscoverRepository _repository;
  static const int _pageSize = 20;
  StreamSubscription<List<Map<String, dynamic>>>? _itemsSubscription;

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

  void _watchItemAvailability() {
    _itemsSubscription = Supabase.instance.client
        .from('items')
        .stream(primaryKey: ['id'])
        .listen((rows) {
          final currentState = state;
          if (currentState is! DiscoverLoaded) return;

          final availabilityById = <String, bool>{};
          for (final row in rows) {
            final id = row['id']?.toString();
            if (id == null || !row.containsKey('available')) continue;
            availabilityById[id] = row['available'] == true;
          }
          if (availabilityById.isEmpty) return;

          var changed = false;
          final updatedTools = currentState.tools
              .map((tool) {
                final available = availabilityById[tool.id];
                if (available == null || available == tool.available)
                  return tool;
                changed = true;
                return tool.copyWith(available: available);
              })
              .toList(growable: false);

          if (!changed || isClosed) return;
          emit(currentState.copyWith(tools: updatedTools));
        });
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

  @override
  Future<void> close() {
    _itemsSubscription?.cancel();
    return super.close();
  }
}
