import '../../domain/repositories/favorites_repository.dart';
import '../datasources/favorites_local_data_source.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  FavoritesRepositoryImpl({required FavoritesLocalDataSource localDataSource})
    : _localDataSource = localDataSource;

  final FavoritesLocalDataSource _localDataSource;

  @override
  Future<List<String>> getFavorites() {
    return _localDataSource.getFavoriteIds();
  }

  @override
  Future<bool> isFavorite(String itemId) async {
    final favorites = await getFavorites();
    return favorites.contains(itemId);
  }

  @override
  Future<List<String>> toggleFavorite(String itemId) async {
    final favorites = await getFavorites();
    final updatedFavorites = List<String>.from(favorites);

    if (updatedFavorites.contains(itemId)) {
      updatedFavorites.remove(itemId);
    } else {
      updatedFavorites.add(itemId);
    }

    await _localDataSource.saveFavoriteIds(updatedFavorites);
    return updatedFavorites;
  }
}
