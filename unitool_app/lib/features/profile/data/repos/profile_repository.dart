import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/features/profile/data/models/user_profile_model.dart';

class ProfileRepository {
  final SupabaseClient _supabaseClient = Supabase.instance.client;

  Future<UserProfileModel> fetchUserProfile() async {
    final user = _supabaseClient.auth.currentUser;

    if (user == null) {
      throw Exception("User session missing.");
    }

    final futures = await Future.wait<dynamic>([
      _supabaseClient.from('profiles').select().eq('id', user.id).maybeSingle(),

      _supabaseClient.from('items').select('id').eq('owner_id', user.id),

      _supabaseClient
          .from('rentals')
          .select('id')
          .eq('borrower_id', user.id)
          .eq('status', 'active'),

      _supabaseClient
          .from('rentals')
          .select('price,status')
          .or('lender_id.eq.${user.id},owner_id.eq.${user.id}'),

      _supabaseClient
          .from('rentals')
          .select('price,status')
          .or('borrower_id.eq.${user.id},renter_id.eq.${user.id}'),
    ]);

    final profileData = futures[0] as Map<String, dynamic>?;

    if (profileData == null) {
      throw Exception("Profile details not found.");
    }

    final itemsListedCount = (futures[1] as List).length;

    final activeRentalsCount = (futures[2] as List).length;

    final earningsList = (futures[3] as List).where(_isCompletedTransaction);

    final totalEarnings = earningsList.fold<double>(
      0.0,
      (sum, item) => sum + ((item['price'] ?? 0) as num).toDouble(),
    );

    final spentList = (futures[4] as List).where(_isCompletedTransaction);

    final totalSpent = spentList.fold<double>(
      0.0,
      (sum, item) => sum + ((item['price'] ?? 0) as num).toDouble(),
    );

    return UserProfileModel.fromJson(
      profileData,
      user.email ?? '',
      itemsListed: itemsListedCount,
      activeRentals: activeRentalsCount,
      totalEarnings: totalEarnings,
      totalSpent: totalSpent,
    );
  }

  /// رفع صورة البروفايل
  Future<String> uploadAvatar(File imageFile) async {
    final user = _supabaseClient.auth.currentUser;

    if (user == null) {
      throw Exception("User session missing.");
    }

    final fileExt = imageFile.path.split('.').last.toLowerCase();

    final fileName =
        '${user.id}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

    final filePath = '${user.id}/$fileName';

    await _supabaseClient.storage
        .from('avatars')
        .upload(
          filePath,
          imageFile,
          fileOptions: FileOptions(
            cacheControl: '3600',
            upsert: true,
            contentType: _contentTypeFor(fileExt),
          ),
        );

    final publicUrl = _supabaseClient.storage
        .from('avatars')
        .getPublicUrl(filePath);

    await _supabaseClient
        .from('profiles')
        .update({'avatar_url': publicUrl})
        .eq('id', user.id);

    return publicUrl;
  }

  Future<void> updateUserProfile({
    required String name,
    required String university,
    required String faculty,
  }) async {
    final user = _supabaseClient.auth.currentUser;

    if (user == null) return;

    await _supabaseClient
        .from('profiles')
        .update({
          'full_name': name,
          'university': university,
          'faculty': faculty,
        })
        .eq('id', user.id);
  }

  Future<void> updatePassword(String newPassword) async {
    await _supabaseClient.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  Future<void> deleteUserAccount() async {
    await _supabaseClient.rpc('delete_user_account');

    await signOut();
  }

  Future<void> signOut() async {
    await _supabaseClient.auth.signOut();
  }

  bool _isCompletedTransaction(dynamic row) {
    if (row is! Map) return false;
    final status = row['status']?.toString().trim().toLowerCase();
    final paymentStatus = row['payment_status']
        ?.toString()
        .trim()
        .toLowerCase();
    const completedStatuses = {
      'active',
      'completed',
      'complete',
      'confirmed',
      'paid',
      'succeeded',
    };

    if (paymentStatus != null && paymentStatus.isNotEmpty) {
      return completedStatuses.contains(paymentStatus);
    }
    return completedStatuses.contains(status);
  }

  String _contentTypeFor(String fileExt) {
    if (fileExt == 'png') return 'image/png';
    if (fileExt == 'webp') return 'image/webp';
    return 'image/jpeg';
  }
}
