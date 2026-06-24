import 'package:equatable/equatable.dart';

enum RequestType {
  borrow,
  rent,
  buy,
  needHelp;

  String get displayName {
    switch (this) {
      case RequestType.borrow:
        return 'Borrow';
      case RequestType.rent:
        return 'Rent';
      case RequestType.buy:
        return 'Buy';
      case RequestType.needHelp:
        return 'Need Help';
    }
  }
}

enum BudgetType {
  free,
  monetary,
  barter;

  String get displayName {
    switch (this) {
      case BudgetType.free:
        return 'Free';
      case BudgetType.monetary:
        return 'Monetary';
      case BudgetType.barter:
        return 'Barter';
    }
  }
}

enum UrgencyLevel {
  normal,
  urgent,
  veryUrgent;

  String get displayName {
    switch (this) {
      case UrgencyLevel.normal:
        return 'Normal';
      case UrgencyLevel.urgent:
        return 'Urgent';
      case UrgencyLevel.veryUrgent:
        return 'Very Urgent';
    }
  }
}

enum RequestStatus {
  open,
  inProgress,
  resolved,
  closed;

  String get displayName {
    switch (this) {
      case RequestStatus.open:
        return 'Open';
      case RequestStatus.inProgress:
        return 'In Progress';
      case RequestStatus.resolved:
        return 'Resolved';
      case RequestStatus.closed:
        return 'Closed';
    }
  }
}

class ShareHubRequest extends Equatable {
  final String id;
  final String userId;
  final String userName;
  final String userUniversity;
  final String title;
  final String description;
  final RequestType requestType;
  final BudgetType budgetType;
  final UrgencyLevel urgency;
  final String category;
  final List<String> images;
  final String? location;
  final int likesCount;
  final int offersCount;
  final RequestStatus status;
  final String? acceptedOfferId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ShareHubRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userUniversity,
    required this.title,
    required this.description,
    required this.requestType,
    required this.budgetType,
    required this.urgency,
    required this.category,
    this.images = const [],
    this.location,
    this.likesCount = 0,
    this.offersCount = 0,
    this.status = RequestStatus.open,
    this.acceptedOfferId,
    required this.createdAt,
    required this.updatedAt,
  });

  ShareHubRequest copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userUniversity,
    String? title,
    String? description,
    RequestType? requestType,
    BudgetType? budgetType,
    UrgencyLevel? urgency,
    String? category,
    List<String>? images,
    String? location,
    int? likesCount,
    int? offersCount,
    RequestStatus? status,
    String? acceptedOfferId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShareHubRequest(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userUniversity: userUniversity ?? this.userUniversity,
      title: title ?? this.title,
      description: description ?? this.description,
      requestType: requestType ?? this.requestType,
      budgetType: budgetType ?? this.budgetType,
      urgency: urgency ?? this.urgency,
      category: category ?? this.category,
      images: images ?? this.images,
      location: location ?? this.location,
      likesCount: likesCount ?? this.likesCount,
      offersCount: offersCount ?? this.offersCount,
      status: status ?? this.status,
      acceptedOfferId: acceptedOfferId ?? this.acceptedOfferId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        userName,
        userUniversity,
        title,
        description,
        requestType,
        budgetType,
        urgency,
        category,
        images,
        location,
        likesCount,
        offersCount,
        status,
        acceptedOfferId,
        createdAt,
        updatedAt,
      ];
}