import 'dart:io';

class AddItemModel {
  AddItemModel({
    this.existingImageUrls = const [],
    this.images = const [],
    this.title = '',
    this.category = 'Calculators',
    this.description = '',
    this.condition = 'Brand New',
    this.price = 0.0,
    this.deposit,
    this.rentalPeriod = 'Per Day',
    this.availabilityDate,
    this.location = '',
    this.latitude,
    this.longitude,
    this.listingType = 'rent',
  });

  List<String> existingImageUrls;
  List<File> images;
  String title;
  String category;
  String description;
  String condition;
  double price;
  double? deposit;
  String rentalPeriod;
  DateTime? availabilityDate;
  String location;
  double? latitude;
  double? longitude;
  String listingType;

  bool get isForRent => listingType == 'rent';
  bool get isForSale => listingType == 'sale';

  Map<String, Object?> toSupabaseJson(
    String ownerId,
    List<String> uploadedImagePaths, {
    bool includeAvailability = true,
  }) {
    final payload = {
      'owner_id': ownerId,
      'title': title.trim(),
      'description': description.trim(),
      'category': category.trim(),
      'condition': condition.trim(),
      'price': price,
      'listing_type': listingType,
      'rental_period': isForRent ? rentalPeriod.trim() : 'sale_only',
      'availability_date': availabilityDate?.toIso8601String().split('T').first,
      'location': location.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'deposit': isForRent ? deposit : null,
      'image_paths': [...existingImageUrls, ...uploadedImagePaths],
    };
    if (includeAvailability) {
      payload['available'] = true;
    }
    return payload;
  }
}
