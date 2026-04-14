class ToolModel {
  final String id;
  final String title;
  final String image;
  final double price;
  final String priceUnit;
  final double rating;
  final String location;
  final String category;
  final String type; // 'rent' or 'sell'
  final Owner owner;

  ToolModel({
    required this.id,
    required this.title,
    required this.image,
    required this.price,
    required this.priceUnit,
    required this.rating,
    required this.location,
    required this.category,
    required this.type,
    required this.owner,
  });
}

class Owner {
  final String name;
  final String avatar;
  Owner({required this.name, required this.avatar});
}

// الـ Mock Data اللي طلبتيها بفلاتر
final List<ToolModel> mockTools = [
  ToolModel(
    id: "1",
    title: "Arduino Starter Kit",
    image: "assets/images/arduino.jpg",
    price: 8,
    priceUnit: "week",
    rating: 4.8,
    location: "Engineering Building",
    category: "Electronics",
    type: "rent",
    owner: Owner(name: "Ahmed K.", avatar: "🧑‍💻"),
  ),
  ToolModel(
    id: "2",
    title: "Chemistry Lab Kit",
    image: "assets/images/labkit.jpg",
    price: 25,
    priceUnit: "month",
    rating: 4.5,
    location: "Science Campus",
    category: "Lab",
    type: "rent",
    owner: Owner(name: "Sara M.", avatar: "👩‍🔬"),
  ),
  //TODO: Add more mock tools here for testing
];
