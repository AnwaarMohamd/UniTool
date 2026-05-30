import 'dart:io';

class AddItemModel {
  // Step 1
  List<File> images;
  String title;
  String category;
  String description;
  String condition;

  // Step 2
  double price;
  double? deposit;
  String rentalPeriod;

  // Step 3
  DateTime? availabilityDate;
  String location;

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

  // الدالة النهائية لتحويل البيانات إلى JSON مطابق تماماً لأعمدة جدول Supabase المرفق
  Map<String, dynamic> toSupabaseJson(String ownerId, List<String> uploadedImagePaths) {
    return {
      'owner_id': ownerId,
      'title': title,
      'description': description,
      'category': category,
      'condition': condition,
      'price': price,
      'rental_period': rentalPeriod,
      'availability_date': availabilityDate?.toIso8601String().split('T').first, // بصيغة YYYY-MM-DD تناسب نوع date
      'location': location,
      'deposit': deposit,
      'image_paths': uploadedImagePaths, // مصفوفة الـ _text للصور
      'available': true,
    };
  }
}