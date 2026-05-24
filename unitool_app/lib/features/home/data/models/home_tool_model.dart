// lib/features/tools/data/models/tool_model.dart
class ToolModel {
  final String id;
  final String title;
  final String description;
  final double price;
  final String rentalPeriod;
  final String condition;
  final String imageUrl;
  final String category;
  final String location;
  final bool available;

  // بيانات صاحب الأداة
  final String ownerName;
  final String ownerUniversity;
  final String ownerAvatar;

  ToolModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.rentalPeriod,
    required this.condition,
    required this.imageUrl,
    required this.category,
    required this.location,
    required this.available,
    required this.ownerName,
    required this.ownerUniversity,
    required this.ownerAvatar,
  });

  factory ToolModel.fromSupabase(Map<String, dynamic> json) {
    // معالجة الصور
    String fetchedImageUrl = 'https://placehold.co/600x400/png';
    if (json['image_paths'] != null && (json['image_paths'] as List).isNotEmpty) {
      fetchedImageUrl = (json['image_paths'] as List).first.toString();
    }

    // 🔥 مهم: الـ Join باسم owner وليس profiles
    final ownerMap = json['owner'] as Map<String, dynamic>? ?? {};

    return ToolModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? 'No Title',
      description: json['description'] ?? '',
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0,
      rentalPeriod: json['rental_period'] ?? 'Day',
      condition: json['condition'] ?? 'Good',
      category: json['category'] ?? 'General',
      location: json['location'] ?? '',
      available: json['available'] ?? true,
      imageUrl: fetchedImageUrl,

      ownerName: ownerMap['full_name'] ?? 'Unknown Student',
      ownerUniversity: ownerMap['university'] ?? 'Unknown University',
      ownerAvatar: ownerMap['avatar_url'] ?? 'https://ui-avatars.com/api/?name=Owner',
    );
  }
}