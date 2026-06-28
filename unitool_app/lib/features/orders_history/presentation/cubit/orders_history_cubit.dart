// lib/features/orders_history/presentation/cubit/orders_history_cubit.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../home/data/models/home_tool_model.dart';
import '../../data/repos/orders_history_repository.dart';
import 'orders_history_state.dart';

class OrdersHistoryCubit extends Cubit<OrdersHistoryState> {
  final OrdersHistoryRepository _repository;

  OrdersHistoryCubit(this._repository) : super(OrdersHistoryInitial());

  static Future<void> Function()? onOrdersChanged;

  Future<void> loadOrdersHistory() async {
    if (isClosed) return;
    emit(OrdersHistoryLoading());
    try {
      final allItems = await _repository.fetchUserOrdersHistory();

      final rented = allItems
          .where((item) => item.transactionType == 'rent')
          .toList();
      final purchased = allItems
          .where((item) => item.transactionType == 'buy')
          .toList();

      if (isClosed) return;
      emit(OrdersHistoryLoaded(rentedItems: rented, purchasedItems: purchased));
    } catch (e) {
      if (isClosed) return;
      emit(OrdersHistoryError(e.toString()));
    }
  }

  Future<ToolModel> fetchToolById(String itemId) {
    return _repository.fetchToolById(itemId);
  }

  Future<void> deleteRental(String rentalId) async {
    if (isClosed) return;
    await _repository.deleteRental(rentalId);
    await loadOrdersHistory();
  }

  Future<void> returnRental(String rentalId) async {
    if (isClosed) return;
    await _repository.returnRental(rentalId);
    await loadOrdersHistory();
  }

  Future<void> removeRentalFromHistory(String rentalId) async {
    if (isClosed) return;
    await _repository.hideRentalFromHistory(rentalId);
    await loadOrdersHistory();
  }
}
