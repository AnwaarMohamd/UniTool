import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

abstract class ProductDetailsState {}

class ProductDetailsInitial extends ProductDetailsState {}
class ProductDetailsActionLoading extends ProductDetailsState {}

// عند الضغط على Chat يوجهك لغرفة الشات
class ProductDetailsChatReady extends ProductDetailsState {
  final String roomId;
  final ToolModel initialTool; // إضافة بيانات الأداة
  ProductDetailsChatReady({required this.roomId, required this.initialTool});
}

// عند الضغط على Shop/Rent ينقلك لمعاملة مالية
class ProductDetailsCheckoutStarted extends ProductDetailsState {
  final String checkoutType; // 'rent' أو 'buy'
  ProductDetailsCheckoutStarted(this.checkoutType);
}

class ProductDetailsError extends ProductDetailsState {
  final String message;
  ProductDetailsError(this.message);
}