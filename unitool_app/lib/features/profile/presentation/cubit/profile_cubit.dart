import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/profile/data/repos/profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository;

  ProfileCubit(this._repository) : super(ProfileInitial());

  Future<void> loadUserProfile() async {
    if (isClosed) return;
    emit(ProfileLoading());
    try {
      final profileModel = await _repository.fetchUserProfile();
      if (isClosed) return; // حماية بعد جلب البيانات

      final authUser = Supabase.instance.client.auth.currentUser;
      final avatarUrl = authUser?.userMetadata?['avatar_url'];

      emit(ProfileLoaded(profile: profileModel, avatarUrl: avatarUrl));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> updateProfileAvatar(File file) async {
    final currentState = state;
    if (currentState is ProfileLoaded) {
      try {
        if (isClosed) return;
        emit(ProfileActionLoading()); // تفعيل مؤشر الانتظار الفخم

        final newUrl = await _repository.uploadAvatar(file);
        if (isClosed) return; // حماية بعد رفع الصورة

        emit(const ProfileActionSuccess("Profile image updated successfully!"));
        emit(ProfileLoaded(profile: currentState.profile, avatarUrl: newUrl));
      } catch (e) {
        if (isClosed) return;
        emit(ProfileError(e.toString()));
      }
    }
  }

  Future<void> updateProfileDetails({
    required String name,
    required String university,
    required String faculty,
  }) async {
    try {
      if (isClosed) return;
      emit(ProfileActionLoading());

      await _repository.updateUserProfile(
        name: name,
        university: university,
        faculty: faculty,
      );
      if (isClosed) return; // حماية بعد التحديث في السيرفر

      emit(const ProfileActionSuccess("Profile details updated successfully!"));

      // استدعاء دالة جلب البيانات مجدداً
      await loadUserProfile();
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> changePassword(String newPassword) async {
    try {
      if (isClosed) return;
      emit(ProfileActionLoading());

      await _repository.updatePassword(newPassword);
      if (isClosed) return; // حماية بعد تغيير الباسورد

      emit(const ProfileActionSuccess("Password changed successfully!"));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> deleteUserAccount() async {
    try {
      if (isClosed) return;
      emit(ProfileActionLoading());

      await _repository.deleteUserAccount();
      // ملحوظة: غالباً الـ UI هينتقل لصفحة الـ Login هنا والـ Cubit هيقفل
      // لذلك الحماية هنا إجبارية تماماً منعاً لأي كراش أثناء خروج الصفحة
      if (isClosed) return;

      emit(const ProfileActionSuccess("Account deleted successfully!"));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> logout() async {
    try {
      await _repository.signOut();
    } catch (_) {}
  }
}
