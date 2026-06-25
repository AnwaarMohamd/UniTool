import 'package:equatable/equatable.dart';

enum NeedPriority {
  low,
  normal,
  urgent;

  String get displayName {
    switch (this) {
      case NeedPriority.low:
        return 'Low';
      case NeedPriority.normal:
        return 'Medium';
      case NeedPriority.urgent:
        return 'Urgent';
    }
  }

  String get toJson {
    switch (this) {
      case NeedPriority.low:
        return 'low';
      case NeedPriority.normal:
        return 'normal';
      case NeedPriority.urgent:
        return 'urgent';
    }
  }
}

enum RequestStatus {
  active,
  accepted,
  completed;

  String get displayName {
    switch (this) {
      case RequestStatus.active:
        return 'Open';
      case RequestStatus.accepted:
        return 'Accepted';
      case RequestStatus.completed:
        return 'Completed';
    }
  }

  String get toJson {
    switch (this) {
      case RequestStatus.active:
        return 'active';
      case RequestStatus.accepted:
        return 'accepted';
      case RequestStatus.completed:
        return 'completed';
    }
  }
}

class ShareHubRequest extends Equatable {
  final String id;
  final String userId;
  final String userName;
  final String userUniversity;
  final String description;
  final NeedPriority priority;
  final String category;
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
    required this.description,
    required this.priority,
    required this.category,
    this.likesCount = 0,
    this.offersCount = 0,
    this.status = RequestStatus.active,
    this.acceptedOfferId,
    required this.createdAt,
    required this.updatedAt,
  });

  ShareHubRequest copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userUniversity,
    String? description,
    NeedPriority? priority,
    String? category,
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
      description: description ?? this.description,
      priority: priority ?? this.priority,
      category: category ?? this.category,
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
        description,
        priority,
        category,
        likesCount,
        offersCount,
        status,
        acceptedOfferId,
        createdAt,
        updatedAt,
      ];
}