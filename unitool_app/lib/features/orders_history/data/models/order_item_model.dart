// lib/features/orders_history/data/models/order_item_model.dart
class OrderItemModel {
  const OrderItemModel({
    required this.id,
    required this.itemId,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.price,
    required this.transactionType,
    required this.date,
    this.status,
    this.rentalStartDate,
    this.rentalEndDate,
  });

  final String id;
  final String itemId;
  final String title;
  final String category;
  final String imageUrl;
  final double price;
  final String transactionType;
  final DateTime date;
  final String? status;
  final DateTime? rentalStartDate;
  final DateTime? rentalEndDate;

  bool get isActiveRental {
    if (transactionType != 'rent') return false;
    final statusLower = status?.toLowerCase() ?? '';
    const activeStatuses = {'active', 'confirmed', 'paid'};
    if (!activeStatuses.contains(statusLower)) return false;
    if (rentalEndDate == null) return true;
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final endOnly = DateTime(
      rentalEndDate!.year,
      rentalEndDate!.month,
      rentalEndDate!.day,
    );
    return !endOnly.isBefore(todayOnly);
  }

  bool get isExpiredRental {
    if (transactionType != 'rent' || rentalEndDate == null) return false;
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final endOnly = DateTime(
      rentalEndDate!.year,
      rentalEndDate!.month,
      rentalEndDate!.day,
    );
    return endOnly.isBefore(todayOnly);
  }

  factory OrderItemModel.fromRental(
    Map<String, dynamic> rental,
    Map<String, dynamic>? item,
  ) {
    return OrderItemModel(
      id: rental['id']?.toString() ?? '',
      itemId:
          rental['item_id']?.toString() ?? rental['tool_id']?.toString() ?? '',
      title: item?['title']?.toString() ?? 'Rental item',
      category: item?['category']?.toString() ?? 'Rental',
      imageUrl: _firstImageUrl(item),
      price: _numToDouble(rental['price'] ?? rental['total_amount']),
      transactionType: 'rent',
      date: _parseDate(rental['created_at']) ?? DateTime.now(),
      status: rental['status']?.toString(),
      rentalStartDate: _parseDate(rental['start_date']),
      rentalEndDate: _parseDate(rental['end_date']),
    );
  }

  factory OrderItemModel.fromPurchase(
    Map<String, dynamic> purchase,
    Map<String, dynamic>? item,
  ) {
    return OrderItemModel(
      id: purchase['id']?.toString() ?? '',
      itemId:
          purchase['item_id']?.toString() ??
          purchase['tool_id']?.toString() ??
          '',
      title: item?['title']?.toString() ?? 'Shopping item',
      category: item?['category']?.toString() ?? 'Shopping',
      imageUrl: _firstImageUrl(item),
      price: _numToDouble(
        purchase['price'] ??
            purchase['total_price'] ??
            purchase['total_amount'] ??
            purchase['amount'],
      ),
      transactionType: 'buy',
      date: _parseDate(purchase['created_at']) ?? DateTime.now(),
      status: purchase['status']?.toString(),
    );
  }

  static String _firstImageUrl(Map<String, dynamic>? item) {
    final images = item?['image_paths'];
    if (images is List && images.isNotEmpty) return images.first.toString();
    return 'https://placehold.co/300x300/png';
  }

  static double _numToDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
