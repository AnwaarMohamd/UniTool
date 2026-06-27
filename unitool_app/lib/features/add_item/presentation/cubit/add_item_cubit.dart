import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../my_tools/presentation/cubit/my_tools_cubit.dart';
import '../../data/models/add_item_model.dart';
import '../../data/repositories/add_item_exceptions.dart';
import '../../domain/repositories/add_item_repository.dart';

abstract class AddItemState {}

class AddItemInitial extends AddItemState {}

class AddItemFormUpdated extends AddItemState {}

class AddItemPageChanged extends AddItemState {
  AddItemPageChanged(this.currentPage);

  final int currentPage;
}

class AddItemLoading extends AddItemState {}

class AddItemSuccess extends AddItemState {}

class AddItemError extends AddItemState {
  AddItemError(this.message);

  final String message;
}

class AddItemCubit extends Cubit<AddItemState> {
  AddItemCubit({required AddItemRepository repository, this.editingItemId})
    : _repository = repository,
      super(AddItemInitial());

  final AddItemRepository _repository;
  final String? editingItemId;
  final AddItemModel itemData = AddItemModel();

  bool get isEditing => editingItemId != null && editingItemId!.isNotEmpty;

  void loadFromTool({
    required String itemId,
    required String title,
    required String category,
    required String description,
    required String condition,
    required double price,
    required double? deposit,
    required String rentalPeriod,
    required String listingType,
    required DateTime? availabilityDate,
    required String location,
    double? latitude,
    double? longitude,
    required List<String> imageUrls,
  }) {
    itemData.title = title;
    itemData.category = category;
    itemData.description = description;
    itemData.condition = condition;
    itemData.price = price;
    itemData.deposit = deposit;
    itemData.rentalPeriod = rentalPeriod;
    itemData.listingType = listingType;
    itemData.availabilityDate = availabilityDate;
    itemData.location = location;
    itemData.latitude = latitude;
    itemData.longitude = longitude;
    itemData.existingImageUrls = List<String>.from(imageUrls);
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  int currentPage = 0;
  bool isSubmitting = false;

  void setListingType(String listingType) {
    itemData.listingType = listingType == 'sale' ? 'sale' : 'rent';
    if (itemData.isForSale) {
      itemData.rentalPeriod = 'sale_only';
      itemData.deposit = null;
    } else if (itemData.rentalPeriod.trim().isEmpty) {
      itemData.rentalPeriod = 'Per Day';
    }
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  void setImages(List<File> images) {
    itemData.images = images.take(5).toList();
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  void removeExistingImageAt(int index) {
    if (index < 0 || index >= itemData.existingImageUrls.length) return;
    itemData.existingImageUrls = List<String>.from(itemData.existingImageUrls)
      ..removeAt(index);
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  int get totalImageCount =>
      itemData.images.length + itemData.existingImageUrls.length;

  void removeImageAt(int index) {
    if (index < 0 || index >= itemData.images.length) return;
    itemData.images = List<File>.from(itemData.images)..removeAt(index);
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  void updateStep1({
    required String title,
    required String category,
    required String description,
    required String condition,
  }) {
    itemData.title = title.trim();
    itemData.category = category.trim();
    itemData.description = description.trim();
    itemData.condition = condition.trim();
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  void updateStep2({
    required double price,
    double? deposit,
    required String rentalPeriod,
  }) {
    itemData.price = price;
    itemData.deposit = deposit;
    itemData.rentalPeriod = rentalPeriod.isEmpty
        ? 'sale_only'
        : rentalPeriod.trim();
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  void updateStep3({
    required DateTime availabilityDate,
    required String location,
    double? latitude,
    double? longitude,
  }) {
    itemData.availabilityDate = availabilityDate;
    itemData.location = location.trim();
    if (latitude != null) itemData.latitude = latitude;
    if (longitude != null) itemData.longitude = longitude;
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  void setLocation({
    required String locationName,
    required double latitude,
    required double longitude,
  }) {
    itemData.location = locationName.trim();
    itemData.latitude = latitude;
    itemData.longitude = longitude;
    if (isClosed) return;
    emit(AddItemFormUpdated());
  }

  void changePage(int page) {
    currentPage = page;
    if (isClosed) return;
    emit(AddItemPageChanged(currentPage));
  }

  Future<void> submitListing() async {
    if (isSubmitting) return;
    if (isClosed) return;

    isSubmitting = true;
    emit(AddItemLoading());

    try {
      if (isEditing) {
        await _repository.updateItem(itemId: editingItemId!, item: itemData);
      } else {
        await _repository.createItem(itemData);
      }
      if (isClosed) return;
      emit(AddItemSuccess());
      
      // Notify My Tools screen to refresh immediately
      MyToolsCubit.onItemChanged?.call();
    } on AddItemException catch (error) {
      if (isClosed) return;
      emit(AddItemError(error.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        AddItemError(
          'Something went wrong while listing your item. Please try again.',
        ),
      );
    } finally {
      isSubmitting = false;
    }
  }
}
