import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/constants/item_categories.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'package:unitool_app/features/home/data/repos/home_repository.dart';

import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository) : super(HomeInitial()) {
    _watchItemAvailability();
  }

  static Future<void> Function()? onMarketplaceChanged;

  final HomeRepository _repository;
  StreamSubscription<List<Map<String, dynamic>>>? _itemsSubscription;
  List<ToolModel> _cachedTools = [];
  String _userFaculty = 'Engineering';
  Set<String> _selectedCategories = {};
  Set<String> _selectedConditions = {};
  Set<String> _selectedListingTypes = {};
  Set<String> _selectedStatuses = {};
  String _searchQuery = '';

  List<String> getCategories() => ['All', ...ItemCategories.all];

  Future<void> loadHomeContent() async {
    if (isClosed) return;
    emit(HomeLoading());

    try {
      _userFaculty = await _repository.fetchUserFaculty();
      if (isClosed) return;

      _cachedTools = await _repository.fetchHomeTools();
      if (isClosed) return;

      _emitFilteredState();
    } catch (error) {
      if (isClosed) return;
      emit(HomeError(error.toString()));
    }
  }

  void _watchItemAvailability() {
    _itemsSubscription = Supabase.instance.client
        .from('items')
        .stream(primaryKey: ['id'])
        .listen((rows) {
          final availabilityById = <String, bool>{};
          for (final row in rows) {
            final id = row['id']?.toString();
            if (id == null || !row.containsKey('available')) continue;
            availabilityById[id] = row['available'] == true;
          }
          if (availabilityById.isEmpty || _cachedTools.isEmpty) return;

          var changed = false;
          _cachedTools = _cachedTools
              .map((tool) {
                final available = availabilityById[tool.id];
                if (available == null || available == tool.available)
                  return tool;
                changed = true;
                return tool.copyWith(available: available);
              })
              .toList(growable: false);

          if (changed) _emitFilteredState();
        });
  }

  void updateFilters({
    String? searchTxt,
    Set<String>? categories,
    Set<String>? conditions,
    Set<String>? listingTypes,
    Set<String>? statuses,
  }) {
    if (searchTxt != null) _searchQuery = searchTxt;
    if (categories != null) _selectedCategories = categories;
    if (conditions != null) _selectedConditions = conditions;
    if (listingTypes != null) _selectedListingTypes = listingTypes;
    if (statuses != null) _selectedStatuses = statuses;
    _emitFilteredState();
  }

  void toggleCategory(String category) {
    if (category == 'All') {
      _selectedCategories = {};
    } else {
      final updated = Set<String>.from(_selectedCategories);
      if (updated.contains(category)) {
        updated.remove(category);
      } else {
        updated.add(category);
      }
      _selectedCategories = updated;
    }
    _emitFilteredState();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategories = {};
    _selectedConditions = {};
    _selectedListingTypes = {};
    _selectedStatuses = {};
    _emitFilteredState();
  }

  void _emitFilteredState() {
    if (isClosed) return;

    var filtered = _cachedTools;

    if (_selectedCategories.isNotEmpty) {
      filtered = filtered
          .where(
            (tool) => _selectedCategories.any(
              (category) =>
                  tool.category.toLowerCase() == category.toLowerCase(),
            ),
          )
          .toList();
    }

    if (_selectedConditions.isNotEmpty) {
      filtered = filtered
          .where(
            (tool) => _selectedConditions.any(
              (condition) =>
                  tool.condition.toLowerCase() == condition.toLowerCase(),
            ),
          )
          .toList();
    }

    if (_selectedListingTypes.isNotEmpty) {
      filtered = filtered.where((tool) {
        if (_selectedListingTypes.contains('Rent') && tool.isForRent) {
          return true;
        }
        if (_selectedListingTypes.contains('Sale') && tool.isForSale) {
          return true;
        }
        return false;
      }).toList();
    }

    if (_selectedStatuses.isNotEmpty) {
      filtered = filtered.where((tool) {
        if (_selectedStatuses.contains('Available') && tool.available) {
          return true;
        }
        if (_selectedStatuses.contains('Unavailable') && !tool.available) {
          return true;
        }
        return false;
      }).toList();
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered
          .where(
            (tool) =>
                tool.title.toLowerCase().contains(query) ||
                tool.description.toLowerCase().contains(query),
          )
          .toList();
    }

    emit(
      HomeLoaded(
        allTools: _cachedTools,
        filteredTools: filtered,
        rentalTools: filtered.where((tool) => tool.isForRent).toList(),
        saleTools: filtered.where((tool) => tool.isForSale).toList(),
        selectedCategories: Set<String>.from(_selectedCategories),
        selectedConditions: Set<String>.from(_selectedConditions),
        selectedListingTypes: Set<String>.from(_selectedListingTypes),
        selectedStatuses: Set<String>.from(_selectedStatuses),
        userFaculty: _userFaculty,
        searchQuery: _searchQuery,
        categories: getCategories(),
      ),
    );
  }

  @override
  Future<void> close() {
    _itemsSubscription?.cancel();
    if (onMarketplaceChanged == loadHomeContent) {
      onMarketplaceChanged = null;
    }
    return super.close();
  }
}
