// lib/features/profile/data/models/user_profile_model.dart

class UserProfileModel {
  final String id;
  final String fullName;
  final String email;
  final String university;
  final String faculty;
  final String studentIdUrl;
  final String avatarUrl;

  final int itemsListed;
  final int activeRentals;
  final double totalEarnings;
  final double totalSpent;

  const UserProfileModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.university,
    required this.faculty,
    required this.studentIdUrl,
    this.avatarUrl = '',
    this.itemsListed = 0,
    this.activeRentals = 0,
    this.totalEarnings = 0.0,
    this.totalSpent = 0.0,
  });

  UserProfileModel copyWith({
    String? fullName,
    String? university,
    String? faculty,
    String? avatarUrl,
    int? itemsListed,
    int? activeRentals,
    double? totalEarnings,
    double? totalSpent,
  }) {
    return UserProfileModel(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      university: university ?? this.university,
      faculty: faculty ?? this.faculty,
      studentIdUrl: studentIdUrl,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      itemsListed: itemsListed ?? this.itemsListed,
      activeRentals: activeRentals ?? this.activeRentals,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      totalSpent: totalSpent ?? this.totalSpent,
    );
  }

  // تحويل البيانات القادمة من ديسيبل Supabase Map إلى Model object
  factory UserProfileModel.fromJson(
    Map<String, dynamic> json,
    String authEmail, {
    int itemsListed = 0,
    int activeRentals = 0,
    double totalEarnings = 0.0,
    double totalSpent = 0.0,
  }) {
    return UserProfileModel(
      id: json['id'] ?? '',
      fullName: json['full_name'] ?? json['name'] ?? 'User',
      email: json['email'] ?? authEmail,
      university: json['university'] ?? 'University',
      faculty: json['faculty'] ?? 'Faculty',
      studentIdUrl: json['student_id_path'] ?? json['student_id_url'] ?? '',
      avatarUrl: json['avatar_url']?.toString() ?? '',
      itemsListed: itemsListed,
      activeRentals: activeRentals,
      totalEarnings: totalEarnings,
      totalSpent: totalSpent,
    );
  }
}
