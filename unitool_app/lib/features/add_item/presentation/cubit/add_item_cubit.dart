import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models/add_item_model.dart';

abstract class AddItemState {}

class AddItemInitial extends AddItemState {}

class AddItemPageChanged extends AddItemState {
  final int currentPage;
  AddItemPageChanged(this.currentPage);
}

class AddItemLoading extends AddItemState {}

class AddItemSuccess extends AddItemState {}

class AddItemError extends AddItemState {
  final String message;
  AddItemError(this.message);
}

class AddItemCubit extends Cubit<AddItemState> {
  AddItemCubit() : super(AddItemInitial());

  final AddItemModel itemData = AddItemModel();
  int currentPage = 0;

  void updateStep1({
    required String title,
    required String category,
    required String description,
    required String condition,
  }) {
    itemData.title = title;
    itemData.category = category;
    itemData.description = description;
    itemData.condition = condition;
  }

  void updateStep2({
    required double price,
    double? deposit,
    required String rentalPeriod,
  }) {
    itemData.price = price;
    itemData.deposit = deposit;
    itemData.rentalPeriod = rentalPeriod;
  }

  void updateStep3({
    required DateTime availabilityDate,
    required String location,
  }) {
    itemData.availabilityDate = availabilityDate;
    itemData.location = location;
  }

  void changePage(int page) {
    currentPage = page;
    emit(AddItemPageChanged(currentPage));
  }

  Future<void> submitListing() async {
    emit(AddItemLoading());

    try {
      final supabase = Supabase.instance.client;

      final userId = supabase.auth.currentUser!.id;

      final List<String> imageUrls = [];

      for (final image in itemData.images) {
        final path =
            'items/$userId/${DateTime.now().millisecondsSinceEpoch}_${image.path.split('/').last}';

        await supabase.storage.from('item-images').upload(path, image);

        imageUrls.add(supabase.storage.from('item-images').getPublicUrl(path));
      }

      await supabase
          .from('item-images')
          .insert(itemData.toSupabaseJson(userId, imageUrls));

      emit(AddItemSuccess());
    } catch (e) {
      emit(AddItemError(e.toString()));
    }
  }
}
