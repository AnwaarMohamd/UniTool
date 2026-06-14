import 'package:flutter_bloc/flutter_bloc.dart';
import 'product_details_state.dart';

class ProductDetailsCubit extends Cubit<ProductDetailsState> {
  ProductDetailsCubit() : super(ProductDetailsInitial());

  void startChatWithOwner({required String ownerId}) async {
    if (isClosed) return;
    emit(ProductDetailsActionLoading());
    try {
      // هنا نربط مع الـ Repository لإنشاء غرفة شات في Supabase
      await Future.delayed(const Duration(milliseconds: 500)); // محاكاة الـ API
      if (isClosed) return;
      emit(ProductDetailsChatReady("room_xyz_123"));
    } catch (e) {
      if (isClosed) return;
      emit(ProductDetailsError(e.toString()));
    }
  }

  void initiateCheckout({required String toolId, required String type}) {
    if (isClosed) return;
    emit(ProductDetailsCheckoutStarted(type));
  }
}
