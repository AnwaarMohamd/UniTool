abstract class FavoritesState {
  const FavoritesState();
}

class FavoritesInitial extends FavoritesState {
  const FavoritesInitial();
}

class FavoritesLoading extends FavoritesState {
  const FavoritesLoading();
}

class FavoritesLoaded extends FavoritesState {
  const FavoritesLoaded(this.favoriteIds);

  final List<String> favoriteIds;
}

class FavoritesError extends FavoritesState {
  const FavoritesError(this.message);

  final String message;
}
