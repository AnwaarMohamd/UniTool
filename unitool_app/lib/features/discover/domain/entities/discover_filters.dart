class DiscoverFilters {
  const DiscoverFilters({
    this.searchQuery = '',
    this.category,
    this.faculty,
    this.rentalPeriod,
    this.listingType,
    this.minRentalDuration,
    this.maxRentalDuration,
    this.minPrice,
    this.maxPrice,
    this.availableNow = false,
  });

  final String searchQuery;
  final String? category;
  final String? faculty;
  final String? rentalPeriod;
  final String? listingType;
  final int? minRentalDuration;
  final int? maxRentalDuration;
  final double? minPrice;
  final double? maxPrice;
  final bool availableNow;

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty ||
        category != null ||
        faculty != null ||
        rentalPeriod != null ||
        listingType != null ||
        minRentalDuration != null ||
        maxRentalDuration != null ||
        minPrice != null ||
        maxPrice != null ||
        availableNow;
  }

  DiscoverFilters copyWith({
    String? searchQuery,
    String? category,
    String? faculty,
    String? rentalPeriod,
    String? listingType,
    int? minRentalDuration,
    int? maxRentalDuration,
    double? minPrice,
    double? maxPrice,
    bool? availableNow,
    bool clearCategory = false,
    bool clearFaculty = false,
    bool clearRentalPeriod = false,
    bool clearListingType = false,
    bool clearMinRentalDuration = false,
    bool clearMaxRentalDuration = false,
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
      listingType: clearListingType ? null : listingType ?? this.listingType,
      minRentalDuration: clearMinRentalDuration
          ? null
          : minRentalDuration ?? this.minRentalDuration,
      maxRentalDuration: clearMaxRentalDuration
          ? null
          : maxRentalDuration ?? this.maxRentalDuration,
      minPrice: clearMinPrice ? null : minPrice ?? this.minPrice,
      maxPrice: clearMaxPrice ? null : maxPrice ?? this.maxPrice,
      availableNow: availableNow ?? this.availableNow,
    );
  }
}
