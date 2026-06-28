import 'package:equatable/equatable.dart';

enum OfferType {
  sale,
  rental;

  String get displayName {
    switch (this) {
      case OfferType.sale:
        return 'Sale';
      case OfferType.rental:
        return 'Rental';
    }
  }

  String get toJson {
    switch (this) {
      case OfferType.sale:
        return 'sale';
      case OfferType.rental:
        return 'rent';
    }
  }
}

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

  String get toJson {
    switch (this) {
      case OfferStatus.pending:
        return 'pending';
      case OfferStatus.accepted:
        return 'accepted';
      case OfferStatus.rejected:
        return 'rejected';
      case OfferStatus.withdrawn:
        return 'withdrawn';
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
  final String? imageUrl;
  final OfferType offerType;
  final double? price;
  final String? rentalPeriod;
  final OfferStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ShareHubOffer({
    required this.id,
    required this.needId,
    required this.userId,
    required this.userName,
    required this.userUniversity,
    required this.message,
    this.imageUrl,
    required this.offerType,
    this.price,
    this.rentalPeriod,
    this.status = OfferStatus.pending,
    required this.createdAt,
    required this.updatedAt,
  });

  String get displayTitle {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return 'Offer';
    final firstLine = trimmed.split(RegExp(r'\r?\n')).first.trim();
    if (firstLine.length <= 60) return firstLine;
    return '${firstLine.substring(0, 57)}...';
  }

  ShareHubOffer copyWith({
    String? id,
    String? needId,
    String? userId,
    String? userName,
    String? userUniversity,
    String? message,
    String? imageUrl,
    OfferType? offerType,
    double? price,
    String? rentalPeriod,
    OfferStatus? status,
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
      imageUrl: imageUrl ?? this.imageUrl,
      offerType: offerType ?? this.offerType,
      price: price ?? this.price,
      rentalPeriod: rentalPeriod ?? this.rentalPeriod,
      status: status ?? this.status,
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
    imageUrl,
    offerType,
    price,
    rentalPeriod,
    status,
    createdAt,
    updatedAt,
  ];
}
