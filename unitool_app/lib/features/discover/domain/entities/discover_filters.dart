class DiscoverFilters {
  const DiscoverFilters({
    this.searchQuery = '',
    this.category,
    this.faculty,
    this.rentalPeriod,
    this.minPrice,
    this.maxPrice,
    this.availableNow = false,
  });

  final String searchQuery;
  final String? category;
  final String? faculty;
  final String? rentalPeriod;
  final double? minPrice;
  final double? maxPrice;
  final bool availableNow;

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty ||
        category != null ||
        faculty != null ||
        rentalPeriod != null ||
        minPrice != null ||
        maxPrice != null ||
        availableNow;
  }

  DiscoverFilters copyWith({
    String? searchQuery,
    String? category,
    String? faculty,
    String? rentalPeriod,
    double? minPrice,
    double? maxPrice,
    bool? availableNow,
    bool clearCategory = false,
    bool clearFaculty = false,
    bool clearRentalPeriod = false,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
  }) {
    return DiscoverFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      category: clearCategory ? null : category ?? this.category,
      faculty: clearFaculty ? null : faculty ?? this.faculty,
      rentalPeriod: clearRentalPeriod
          ? null
          : rentalPeriod ?? this.rentalPeriod,
      minPrice: clearMinPrice ? null : minPrice ?? this.minPrice,
      maxPrice: clearMaxPrice ? null : maxPrice ?? this.maxPrice,
      availableNow: availableNow ?? this.availableNow,
    );
  }
}
