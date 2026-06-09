// lib/features/orders_history/presentation/cubit/orders_history_state.dart
import '../../data/models/order_item_model.dart';

abstract class OrdersHistoryState {}

class OrdersHistoryInitial extends OrdersHistoryState {}

class OrdersHistoryLoading extends OrdersHistoryState {}

class OrdersHistoryLoaded extends OrdersHistoryState {
  final List<OrderItemModel> rentedItems;
  final List<OrderItemModel> purchasedItems;

  OrdersHistoryLoaded({
    required this.rentedItems,
    required this.purchasedItems,
  });
}

class OrdersHistoryError extends OrdersHistoryState {
  final String message;
  OrdersHistoryError(this.message);
}
