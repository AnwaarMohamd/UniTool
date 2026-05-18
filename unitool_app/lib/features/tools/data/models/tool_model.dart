// lib/features/tools/data/models/tool_model.dart
class ToolModel {
  final String id;
  final String name;
  final String category;
  final String location;
  final double price;
  final String priceUnit; // "week", "month", "item"
  final double rating;
  final String imageUrl;
  final bool isRent; // true for Rent, false for Buy
  final bool isAvailable;

  const ToolModel({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.price,
    required this.priceUnit,
    required this.rating,
    required this.imageUrl,
    required this.isRent,
    this.isAvailable = true,
  });
}

// Global mockup database matching UI screenshots completely
final List<ToolModel> mockTools = [
  const ToolModel(
    id: '1',
    name: 'Arduino Starter Kit',
    category: 'Electronics',
    location: 'Engineering Building',
    price: 8.0,
    priceUnit: 'week',
    rating: 4.8,
    imageUrl: 'https://images.unsplash.com/photo-1608564614172-4699958e49d1?q=80&w=300',
    isRent: true,
  ),
  const ToolModel(
    id: '2',
    name: 'Chemistry Lab Kit',
    category: 'Lab',
    location: 'Science Campus',
    price: 25.0,
    priceUnit: 'month',
    rating: 4.5,
    imageUrl: 'https://images.unsplash.com/photo-1516321165247-4aa89a48be28?q=80&w=300',
    isRent: true,
  ),
  const ToolModel(
    id: '3',
    name: 'Drafting Compass Set',
    category: 'Drawing',
    location: 'Arts Building',
    price: 12.0,
    priceUnit: 'item',
    rating: 4.9,
    imageUrl: 'https://images.unsplash.com/photo-1581092160607-ee22621dd758?q=80&w=300',
    isRent: false,
  ),
  const ToolModel(
    id: '4',
    name: 'Scientific Calculator',
    category: 'Electronics',
    location: 'Main Library',
    price: 5.0,
    priceUnit: 'week',
    rating: 4.7,
    imageUrl: 'https://images.unsplash.com/photo-1635070041078-e363dbe005cb?q=80&w=300',
    isRent: true,
  ),
];