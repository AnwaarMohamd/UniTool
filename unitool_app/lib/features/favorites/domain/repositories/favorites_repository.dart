abstract class FavoritesRepository {
  Future<List<String>> getFavorites();

  Future<List<String>> toggleFavorite(String itemId);

  Future<bool> isFavorite(String itemId);
}
