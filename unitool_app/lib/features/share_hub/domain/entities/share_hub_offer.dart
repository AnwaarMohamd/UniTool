import 'package:equatable/equatable.dart';

enum OfferStatus {
  pending,
  accepted,
  rejected,
  withdrawn;

  String get displayName {
    switch (this) {
      case OfferStatus.pending:
        return 'Pending';
      case OfferStatus.accepted:
        return 'Accepted';
      case OfferStatus.rejected:
        return 'Rejected';
      case OfferStatus.withdrawn:
        return 'Withdrawn';
    }
  }
}

class ShareHubOffer extends Equatable {
  final String id;
  final String needId;
  final String userId;
  final String userName;
  final String userUniversity;
  final String message;
  final OfferStatus status;
  final double? proposedPrice;
  final String? proposedDuration;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ShareHubOffer({
    required this.id,
    required this.needId,
    required this.userId,
    required this.userName,
    required this.userUniversity,
    required this.message,
    this.status = OfferStatus.pending,
    this.proposedPrice,
    this.proposedDuration,
    required this.createdAt,
    required this.updatedAt,
  });

  ShareHubOffer copyWith({
    String? id,
    String? needId,
    String? userId,
    String? userName,
    String? userUniversity,
    String? message,
    OfferStatus? status,
    double? proposedPrice,
    String? proposedDuration,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShareHubOffer(
      id: id ?? this.id,
      needId: needId ?? this.needId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userUniversity: userUniversity ?? this.userUniversity,
      message: message ?? this.message,
      status: status ?? this.status,
      proposedPrice: proposedPrice ?? this.proposedPrice,
      proposedDuration: proposedDuration ?? this.proposedDuration,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        needId,
        userId,
        userName,
        userUniversity,
        message,
        status,
        proposedPrice,
        proposedDuration,
        createdAt,
        updatedAt,
      ];
}