import 'package:shared_preferences/shared_preferences.dart';

class CacheHelper {
  static SharedPreferences? _prefs;

  /// Initialize
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Save Data
  static Future<bool> saveData({
    required String key,
    required dynamic value,
  }) async {
    if (value is bool) {
      return await _prefs!.setBool(key, value);
    }

    if (value is String) {
      return await _prefs!.setString(key, value);
    }

    if (value is int) {
      return await _prefs!.setInt(key, value);
    }

    if (value is double) {
      return await _prefs!.setDouble(key, value);
    }

    return false;
  }

  /// Get Data
  static dynamic getData({required String key}) {
    return _prefs!.get(key);
  }

  /// Remove Data
  static Future<bool> removeData({required String key}) async {
    return await _prefs!.remove(key);
  }

  /// Clear All
  static Future<bool> clearData() async {
    return await _prefs!.clear();
  }
}
