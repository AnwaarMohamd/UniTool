// lib/features/profile/presentation/cubit/profile_cubit.dart
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/profile/data/repos/profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository;

  ProfileCubit(this._repository) : super(ProfileInitial());

  static Future<void> Function()? onDashboardChanged;

  /// تحميل بيانات المستخدم
  Future<void> loadUserProfile() async {
    if (isClosed) return;

    emit(ProfileLoading());

    try {
      final profileModel = await _repository.fetchUserProfile();
      if (isClosed) return;

      final authUser = Supabase.instance.client.auth.currentUser;
      final avatarUrl = authUser?.userMetadata?['avatar_url'];

      emit(ProfileLoaded(profile: profileModel, avatarUrl: avatarUrl));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  /// تحديث صورة البروفايل
  Future<void> updateProfileAvatar(File file) async {
    final currentState = state;
    if (currentState is! ProfileLoaded) return;

    if (isClosed) return;
    emit(ProfileActionLoading());

    try {
      final newUrl = await _repository.uploadAvatar(file);
      if (isClosed) return;

      emit(const ProfileActionSuccess("Profile image updated successfully!"));

      // تحديث الحالة بالصورة الجديدة
      emit(ProfileLoaded(profile: currentState.profile, avatarUrl: newUrl));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  /// تحديث بيانات الملف الشخصي
  Future<void> updateProfileDetails({
    required String name,
    required String university,
    required String faculty,
  }) async {
    if (isClosed) return;
    emit(ProfileActionLoading());

    try {
      await _repository.updateUserProfile(
        name: name,
        university: university,
        faculty: faculty,
      );
      if (isClosed) return;

      emit(const ProfileActionSuccess("Profile details updated successfully!"));

      // إعادة تحميل البيانات لضمان التحديث
      await loadUserProfile();
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  /// تغيير كلمة المرور
  Future<void> changePassword(String newPassword) async {
    if (isClosed) return;
    emit(ProfileActionLoading());

    try {
      await _repository.updatePassword(newPassword);
      if (isClosed) return;

      emit(const ProfileActionSuccess("Password changed successfully!"));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  /// حذف الحساب
  Future<void> deleteUserAccount() async {
    if (isClosed) return;
    emit(ProfileActionLoading());

    try {
      await _repository.deleteUserAccount();
      if (isClosed) return;

      emit(const ProfileActionSuccess("Account deleted successfully!"));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  /// تسجيل الخروج
  Future<void> logout() async {
    try {
      await _repository.signOut();
    } catch (e) {
      // لا نعرض خطأ عند تسجيل الخروج حتى لو فشل
      print("Logout error: $e");
    }
  }
}
