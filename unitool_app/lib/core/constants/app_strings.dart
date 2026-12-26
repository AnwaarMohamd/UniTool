class AppStrings {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  // Google OAuth
  static const String googleRedirectUrl = 'com.unitool.app://login-callback';

  static bool get hasSupabaseConfig =>
      supabaseUrl.trim().isNotEmpty && supabaseKey.trim().isNotEmpty;
}
