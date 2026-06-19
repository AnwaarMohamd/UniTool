/// Fixed category list shared across Add Item, Home filters, and Browse.
class ItemCategories {
  ItemCategories._();

  static const List<String> all = [
    'Engineering Tools',
    'Calculators',
    'Electronics & Gadgets',
    'Books & Textbooks',
    'Lab Equipment',
    'Art Supplies',
    'Photography Equipment',
    'Sports Equipment',
    'Musical Instruments',
    'Power Tools',
    'Other',
  ];

  static const List<String> conditions = [
    'Brand New',
    'Like New',
    'Good',
    'Fair',
    'Used',
  ];

  static const List<String> listingTypes = ['Rent', 'Sale'];

  static const List<String> availabilityStatuses = ['Available', 'Unavailable'];
}
