// lib/features/profile/data/repos/profile_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/profile/data/models/user_profile_model.dart';

class ProfileRepository {
  final SupabaseClient _supabaseClient = Supabase.instance.client;

  /// جلب بيانات المستخدم الحالية من جدول قواعد البيانات المخصص للملف الشخصي
  Future<UserProfileModel> fetchUserProfile() async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw Exception("User session missing or expired.");
    }

    // الاستعلام من جدول 'profiles' باستخدام المعرّف الفريد للمستخدم الحلي
    final response = await _supabaseClient
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (response == null) {
      throw Exception("Profile details not found in database.");
    }

    return UserProfileModel.fromJson(response, user.email ?? '');
  }

  /// تسجيل الخروج من تطبيق Supabase Auth النهائي
  Future<void> signOut() async {
    await _supabaseClient.auth.signOut();
  }
}
