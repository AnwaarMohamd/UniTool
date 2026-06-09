import 'dart:io';

class AddItemModel {
  AddItemModel({
    this.images = const [],
    this.title = '',
    this.category = 'Calculators',
    this.description = '',
    this.condition = 'Brand New',
    this.price = 0.0,
    this.deposit,
    this.rentalPeriod = 'Per Day',
    this.quantity = 1,
    this.availabilityDate,
    this.location = '',
    this.listingType = 'rent',
  });

  List<File> images;
  String title;
  String category;
  String description;
  String condition;
  double price;
  double? deposit;
  String rentalPeriod;
  int quantity;
  DateTime? availabilityDate;
  String location;
  String listingType;

  bool get isForRent => listingType == 'rent';
  bool get isForSale => listingType == 'sale';

  Map<String, Object?> toSupabaseJson(
    String ownerId,
    List<String> uploadedImagePaths,
  ) {
    return {
      'owner_id': ownerId,
      'title': title.trim(),
      'description': description.trim(),
      'category': category.trim(),
      'condition': condition.trim(),
      'price': price,
      'listing_type': listingType,
      'rental_period': isForRent ? rentalPeriod.trim() : null,
      'availability_date': availabilityDate?.toIso8601String().split('T').first,
      'location': location.trim(),
      'deposit': isForRent ? deposit : null,
      'image_paths': uploadedImagePaths,
      'available': true,
    };
  }
}
