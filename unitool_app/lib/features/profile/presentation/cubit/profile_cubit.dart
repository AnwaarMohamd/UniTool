// lib/features/profile/presentation/cubit/profile_cubit.dart

import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/profile/data/repos/profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository;

  ProfileCubit(this._repository) : super(ProfileInitial());

  Future<void> loadUserProfile() async {
    emit(ProfileLoading());
    try {
      final profileModel = await _repository.fetchUserProfile();
      
      // جلب رابط الصورة الإضافي من بيانات Auth الخارجية (مثل صورة حساب جوجل المزامنة)
      final authUser = Supabase.instance.client.auth.currentUser;
      final avatarUrl = authUser?.userMetadata?['avatar_url'];

      emit(ProfileLoaded(profile: profileModel, avatarUrl: avatarUrl));
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> logout() async {
    try {
      await _repository.signOut();
    } catch (_) {
      // التعامل مع أخطاء تسجيل الخروج إن تطلب الأمر مستقبلاً
    }
  }
}