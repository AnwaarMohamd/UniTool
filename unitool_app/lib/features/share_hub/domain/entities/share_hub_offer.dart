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
        return 'rental';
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
  final String productName;
  final String productDescription;
  final List<String> productImages;
  final OfferType offerType;
  final double? price;
  final String? message;
  final OfferStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ShareHubOffer({
    required this.id,
    required this.needId,
    required this.userId,
    required this.userName,
    required this.userUniversity,
    required this.productName,
    required this.productDescription,
    this.productImages = const [],
    required this.offerType,
    this.price,
    this.message,
    this.status = OfferStatus.pending,
    required this.createdAt,
    required this.updatedAt,
  });

  ShareHubOffer copyWith({
    String? id,
    String? needId,
    String? userId,
    String? userName,
    String? userUniversity,
    String? productName,
    String? productDescription,
    List<String>? productImages,
    OfferType? offerType,
    double? price,
    String? message,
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
      productName: productName ?? this.productName,
      productDescription: productDescription ?? this.productDescription,
      productImages: productImages ?? this.productImages,
      offerType: offerType ?? this.offerType,
      price: price ?? this.price,
      message: message ?? this.message,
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
        productName,
        productDescription,
        productImages,
        offerType,
        price,
        message,
        status,
        createdAt,
        updatedAt,
      ];
}