class ToolModel {
  ToolModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.rentalPeriod,
    required this.condition,
    required this.imageUrl,
    this.imagePaths = const [],
    required this.category,
    required this.location,
    required this.available,
    required this.ownerName,
    required this.ownerUniversity,
    required this.ownerAvatar,
    this.listingType = 'rent',
    this.deposit = 0.0,
    this.quantity = 1,
    this.availabilityDate,
    this.ownerId,
    this.ownerFaculty = 'Unknown Faculty',
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final String description;
  final double price;
  final String rentalPeriod;
  final String condition;
  final String imageUrl;
  final List<String> imagePaths;
  final String category;
  final String location;
  final bool available;
  final String listingType;
  final double deposit;
  final int quantity;
  final DateTime? availabilityDate;
  final String? ownerId;
  final String ownerName;
  final String ownerUniversity;
  final String ownerAvatar;
  final String ownerFaculty;
  final double? latitude;
  final double? longitude;

  ToolModel copyWith({bool? available}) {
    return ToolModel(
      id: id,
      title: title,
      description: description,
      price: price,
      rentalPeriod: rentalPeriod,
      condition: condition,
      imageUrl: imageUrl,
      imagePaths: imagePaths,
      category: category,
      location: location,
      available: available ?? this.available,
      ownerName: ownerName,
      ownerUniversity: ownerUniversity,
      ownerAvatar: ownerAvatar,
      listingType: listingType,
      deposit: deposit,
      quantity: quantity,
      availabilityDate: availabilityDate,
      ownerId: ownerId,
      ownerFaculty: ownerFaculty,
      latitude: latitude,
      longitude: longitude,
    );
  }

  factory ToolModel.fromSupabase(Map<String, dynamic> json) {
    String fetchedImageUrl = 'https://placehold.co/600x400/png';
    final imagePaths = json['image_paths'];
    final parsedImagePaths = imagePaths is List
        ? imagePaths.map((path) => path.toString()).toList(growable: false)
        : const <String>[];
    if (parsedImagePaths.isNotEmpty) {
      fetchedImageUrl = parsedImagePaths.first;
    }

    final ownerMap = json['owner'] as Map<String, dynamic>? ?? {};
    final rawAvailabilityDate = json['availability_date']?.toString();

    return ToolModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'No Title',
      description: json['description']?.toString() ?? '',
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0,
      deposit: (json['deposit'] is num)
          ? (json['deposit'] as num).toDouble()
          : 0.0,
      quantity: (json['quantity'] is num)
          ? (json['quantity'] as num).toInt()
          : 1,
      rentalPeriod: json['rental_period']?.toString() ?? 'Per Day',
      condition: json['condition']?.toString() ?? 'Good',
      category: json['category']?.toString() ?? 'General',
      location: json['location']?.toString() ?? '',
      available: json['available'] == true,
      listingType: _normalizeListingType(json['listing_type']),
      availabilityDate: rawAvailabilityDate == null
          ? null
          : DateTime.tryParse(rawAvailabilityDate)?.toLocal(),
      imageUrl: fetchedImageUrl,
      imagePaths: parsedImagePaths,
      ownerId: json['owner_id']?.toString() ?? ownerMap['id']?.toString(),
      ownerName: ownerMap['full_name']?.toString() ?? 'Unknown Student',
      ownerUniversity:
          ownerMap['university']?.toString() ?? 'Unknown University',
      ownerAvatar:
          ownerMap['avatar_url']?.toString() ??
          'https://ui-avatars.com/api/?name=Owner',
      ownerFaculty: ownerMap['faculty']?.toString() ?? 'Unknown Faculty',
      latitude: (json['latitude'] is num)
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: (json['longitude'] is num)
          ? (json['longitude'] as num).toDouble()
          : null,
    );
  }

  bool get isForRent => listingType == 'rent';
  bool get isForSale => listingType == 'sale';

  String get priceSuffix => isForRent ? ' / $rentalPeriod' : '';

  String get actionLabel => isForRent ? 'Rent Now' : 'Buy Now';

  String get unavailableLabel => isForSale ? 'Sold' : 'Rented';

  String get availabilityLabel => available ? 'Available' : unavailableLabel;

  static String _normalizeListingType(dynamic value) {
    final raw = value?.toString().trim().toLowerCase();
    if (raw == 'sale' || raw == 'sell' || raw == 'purchase') return 'sale';
    return 'rent';
  }
}
