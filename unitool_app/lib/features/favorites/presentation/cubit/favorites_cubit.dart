import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/favorites_repository.dart';
import 'favorites_state.dart';

class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({required FavoritesRepository repository})
    : _repository = repository,
      super(const FavoritesInitial());

  final FavoritesRepository _repository;
  List<String> _favoriteIds = <String>[];

  List<String> get favoriteIds => List.unmodifiable(_favoriteIds);

  Future<void> loadFavorites() async {
    if (isClosed) return;
    emit(const FavoritesLoading());
    try {
      _favoriteIds = await _repository.getFavorites();
      if (isClosed) return;
      emit(FavoritesLoaded(_favoriteIds));
    } catch (_) {
      if (isClosed) return;
      emit(const FavoritesError('Failed to load favorites.'));
    }
  }

  Future<void> toggleFavorite(String itemId) async {
    if (itemId.trim().isEmpty) return;

    try {
      _favoriteIds = await _repository.toggleFavorite(itemId);
      if (isClosed) return;
      emit(FavoritesLoaded(_favoriteIds));
    } catch (_) {
      if (isClosed) return;
      emit(const FavoritesError('Failed to update favorites.'));
    }
  }

  bool isFavorite(String itemId) {
    return _favoriteIds.contains(itemId);
  }

  List<String> getFavorites() {
    return List.unmodifiable(_favoriteIds);
  }
}
