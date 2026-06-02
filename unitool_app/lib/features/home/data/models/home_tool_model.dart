class ToolModel {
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
    this.availabilityDate,
    this.ownerFaculty = 'Unknown Faculty',
  });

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
  final DateTime? availabilityDate;
  final String ownerName;
  final String ownerUniversity;
  final String ownerAvatar;
  final String ownerFaculty;

  factory ToolModel.fromSupabase(Map<String, dynamic> json) {
    String fetchedImageUrl = 'https://placehold.co/600x400/png';
    final imagePaths = json['image_paths'];
    if (imagePaths is List && imagePaths.isNotEmpty) {
      fetchedImageUrl = imagePaths.first.toString();
    }

    final ownerMap = json['owner'] as Map<String, dynamic>? ?? {};
    final rawAvailabilityDate = json['availability_date']?.toString();

    return ToolModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'No Title',
      description: json['description']?.toString() ?? '',
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0,
      rentalPeriod: json['rental_period']?.toString() ?? 'Per Day',
      condition: json['condition']?.toString() ?? 'Good',
      category: json['category']?.toString() ?? 'General',
      location: json['location']?.toString() ?? '',
      available: json['available'] == true,
      availabilityDate: rawAvailabilityDate == null
          ? null
          : DateTime.tryParse(rawAvailabilityDate),
      imageUrl: fetchedImageUrl,
      ownerName: ownerMap['full_name']?.toString() ?? 'Unknown Student',
      ownerUniversity:
          ownerMap['university']?.toString() ?? 'Unknown University',
      ownerAvatar:
          ownerMap['avatar_url']?.toString() ??
          'https://ui-avatars.com/api/?name=Owner',
      ownerFaculty: ownerMap['faculty']?.toString() ?? 'Unknown Faculty',
    );
  }
}
