// lib/features/checkout/data/models/rental_request_model.dart
class RentalRequestModel {
  final String toolId;
  final DateTime startDate;
  final DateTime endDate;
  final double totalAmount;
  final double securityDeposit;

  RentalRequestModel({
    required this.toolId,
    required this.startDate,
    required this.endDate,
    required this.totalAmount,
    required this.securityDeposit,
  });

  Map<String, dynamic> toJson() {
    return {
      'tool_id': toolId,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'total_amount': totalAmount,
      'security_deposit': securityDeposit,
    };
  }
}