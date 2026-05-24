import 'package:unitool_app/features/profile/data/models/user_profile_model.dart';

abstract class ProfileState {
  const ProfileState();
}

class ProfileInitial extends ProfileState {}
class ProfileLoading extends ProfileState {}
class ProfileLoaded extends ProfileState {
  final UserProfileModel profile;
  final String? avatarUrl;
  const ProfileLoaded({required this.profile, this.avatarUrl});
}
class ProfileError extends ProfileState {
  final String message;
  const ProfileError(this.message);
}

// حالات التحديث الفرعية
class ProfileActionLoading extends ProfileState {}
class ProfileActionSuccess extends ProfileState {
  final String message;
  const ProfileActionSuccess(this.message);
}