class DiscoverFilters {
  const DiscoverFilters({
    this.searchQuery = '',
    this.categories = const {},
    this.conditions = const {},
    this.faculties = const {},
    this.rentalPeriods = const {},
    this.listingTypes = const {},
    this.statuses = const {},
    this.minRentalDuration,
    this.maxRentalDuration,
    this.minPrice,
    this.maxPrice,
    this.availableNow = false,
  });

  final String searchQuery;
  final Set<String> categories;
  final Set<String> conditions;
  final Set<String> faculties;
  final Set<String> rentalPeriods;
  final Set<String> listingTypes;
  final Set<String> statuses;
  final int? minRentalDuration;
  final int? maxRentalDuration;
  final double? minPrice;
  final double? maxPrice;
  final bool availableNow;

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty ||
        categories.isNotEmpty ||
        conditions.isNotEmpty ||
        faculties.isNotEmpty ||
        rentalPeriods.isNotEmpty ||
        listingTypes.isNotEmpty ||
        statuses.isNotEmpty ||
        minRentalDuration != null ||
        maxRentalDuration != null ||
        minPrice != null ||
        maxPrice != null ||
        availableNow;
  }

  DiscoverFilters copyWith({
    String? searchQuery,
    Set<String>? categories,
    Set<String>? conditions,
    Set<String>? faculties,
    Set<String>? rentalPeriods,
    Set<String>? listingTypes,
    Set<String>? statuses,
    int? minRentalDuration,
    int? maxRentalDuration,
    double? minPrice,
    double? maxPrice,
    bool? availableNow,
    bool clearMinRentalDuration = false,
    bool clearMaxRentalDuration = false,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
  }) {
    return DiscoverFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      categories: categories ?? this.categories,
      conditions: conditions ?? this.conditions,
      faculties: faculties ?? this.faculties,
      rentalPeriods: rentalPeriods ?? this.rentalPeriods,
      listingTypes: listingTypes ?? this.listingTypes,
      statuses: statuses ?? this.statuses,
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
