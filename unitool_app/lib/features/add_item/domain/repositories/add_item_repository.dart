import '../../data/models/add_item_model.dart';

abstract class AddItemRepository {
  Future<void> createItem(AddItemModel item);

  Future<void> updateItem({
    required String itemId,
    required AddItemModel item,
  });
}
