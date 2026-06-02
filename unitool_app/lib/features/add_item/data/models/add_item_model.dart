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
    this.availabilityDate,
    this.location = '',
  });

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
      'rental_period': rentalPeriod.trim(),
      'availability_date': availabilityDate?.toIso8601String().split('T').first,
      'location': location.trim(),
      'deposit': deposit,
      'image_paths': uploadedImagePaths,
      'available': true,
    };
  }
}
