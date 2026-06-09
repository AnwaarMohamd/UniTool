// lib/features/checkout/presentation/cubit/checkout_state.dart
abstract class CheckoutState {}

class CheckoutInitial extends CheckoutState {}

class CheckoutPriceCalculated extends CheckoutState {
  final int totalDays;
  final int units;
  final String unitLabel;
  final String rentalPeriod;
  final double rentalPrice;
  final double securityDeposit;
  double get totalPrice => rentalPrice + securityDeposit;

  CheckoutPriceCalculated({
    required this.totalDays,
    required this.units,
    required this.unitLabel,
    required this.rentalPeriod,
    required this.rentalPrice,
    required this.securityDeposit,
  });
}

class CheckoutPaymentLoading extends CheckoutState {}
class CheckoutPaymentSuccess extends CheckoutState {}
class CheckoutPaymentError extends CheckoutState {
  final String message;
  CheckoutPaymentError(this.message);
}
