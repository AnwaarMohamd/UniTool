import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';
import 'product_details_state.dart';

class ProductDetailsCubit extends Cubit<ProductDetailsState> {
  ProductDetailsCubit() : super(ProductDetailsInitial());

  void startChatWithOwner({required ToolModel tool}) async {
    if (isClosed) return;
    emit(ProductDetailsActionLoading());
    try {
      // الربط مع الـ Repository لإنشاء أو جلب الغرفة
      await Future.delayed(const Duration(milliseconds: 500)); // محاكاة الـ API
      if (isClosed) return;
      emit(ProductDetailsChatReady(roomId: "room_xyz_123", initialTool: tool));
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
