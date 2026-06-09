// lib/features/checkout/presentation/cubit/checkout_cubit.dart
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../home/data/models/home_tool_model.dart';
import '../../data/models/rental_request_model.dart';
import '../../data/repos/checkout_repository.dart';
import 'checkout_state.dart';

class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit(this._checkoutRepository) : super(CheckoutInitial());

  final CheckoutRepository _checkoutRepository;
  DateTime? selectedStartDate;
  DateTime? selectedEndDate;
  CheckoutPriceCalculated? lastCalculation;

  void calculateRentalPrice(ToolModel tool) {
    if (selectedStartDate == null || selectedEndDate == null) return;

    if (selectedStartDate!.isAfter(selectedEndDate!)) {
      if (isClosed) return;
      emit(CheckoutPaymentError('Start date must be before the end date.'));
      return;
    }

    final totalDays = selectedEndDate!.difference(selectedStartDate!).inDays + 1;
    final period = _normalizePeriod(tool.rentalPeriod);
    final units = _unitsForPeriod(totalDays, period);
    final rentalPrice = units * tool.price;

    final calculation = CheckoutPriceCalculated(
      totalDays: totalDays,
      units: units,
      unitLabel: _unitLabel(period, units),
      rentalPeriod: tool.rentalPeriod,
      rentalPrice: rentalPrice,
      securityDeposit: tool.deposit,
    );
    lastCalculation = calculation;
    if (isClosed) return;
    emit(calculation);
  }

  Future<void> confirmRentalAndPay({
    required ToolModel tool,
    required double calculatedTotal,
    required String userEmail,
  }) async {
    if (selectedStartDate == null || selectedEndDate == null) {
      if (isClosed) return;
      emit(CheckoutPaymentError('Please choose the rental dates first.'));
      return;
    }

    if (isClosed) return;
    emit(CheckoutPaymentLoading());

    final request = RentalRequestModel(
      toolId: tool.id,
      startDate: selectedStartDate!,
      endDate: selectedEndDate!,
      totalAmount: calculatedTotal,
      securityDeposit: tool.deposit,
    );

    try {
      await _checkoutRepository.processRentalPayment(
        rentalRequest: request,
        tool: tool,
        userEmail: userEmail,
      );
      if (isClosed) return;
      emit(CheckoutPaymentSuccess());
    } catch (e) {
      if (isClosed) return;
      emit(CheckoutPaymentError(e.toString()));
    }
  }

  String _normalizePeriod(String period) {
    final value = period.trim().toLowerCase();
    if (value.contains('hour')) return 'hour';
    if (value.contains('week')) return 'week';
    if (value.contains('month')) return 'month';
    if (value.contains('semester')) return 'semester';
    return 'day';
  }

  int _unitsForPeriod(int totalDays, String period) {
    final safeDays = totalDays < 1 ? 1 : totalDays;
    switch (period) {
      case 'hour':
        return safeDays * 24;
      case 'week':
        return (safeDays / 7).ceil();
      case 'month':
        return (safeDays / 30).ceil();
      case 'semester':
        return (safeDays / 120).ceil();
      case 'day':
      default:
        return safeDays;
    }
  }

  String _unitLabel(String period, int units) {
    final names = {
      'hour': 'hour',
      'day': 'day',
      'week': 'week',
      'month': 'month',
      'semester': 'semester',
    };
    final name = names[period] ?? 'day';
    return units == 1 ? name : '${name}s';
  }
}
