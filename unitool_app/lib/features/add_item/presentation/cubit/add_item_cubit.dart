import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  AddItemCubit({required AddItemRepository repository})
    : _repository = repository,
      super(AddItemInitial());

  final AddItemRepository _repository;
  final AddItemModel itemData = AddItemModel();

  int currentPage = 0;
  bool isSubmitting = false;

  void setImages(List<File> images) {
    itemData.images = images.take(5).toList();
    emit(AddItemFormUpdated());
  }

  void removeImageAt(int index) {
    if (index < 0 || index >= itemData.images.length) return;
    itemData.images = List<File>.from(itemData.images)..removeAt(index);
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
    emit(AddItemFormUpdated());
  }

  void updateStep2({
    required double price,
    double? deposit,
    required String rentalPeriod,
  }) {
    itemData.price = price;
    itemData.deposit = deposit;
    itemData.rentalPeriod = rentalPeriod.trim();
    emit(AddItemFormUpdated());
  }

  void updateStep3({
    required DateTime availabilityDate,
    required String location,
  }) {
    itemData.availabilityDate = availabilityDate;
    itemData.location = location.trim();
    emit(AddItemFormUpdated());
  }

  void changePage(int page) {
    currentPage = page;
    emit(AddItemPageChanged(currentPage));
  }

  Future<void> submitListing() async {
    if (isSubmitting) return;

    isSubmitting = true;
    emit(AddItemLoading());

    try {
      await _repository.createItem(itemData);
      emit(AddItemSuccess());
    } on AddItemException catch (error) {
      emit(AddItemError(error.message));
    } catch (_) {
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
