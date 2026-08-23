// lib/core/shared_prefs.dart

import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsHelper {
  static const String _keyPersonName = 'person_name';
  static const String _keyPersonDisplay = 'person_display';
  static const String _keyPhotoCountPrefix = 'photo_count_';

  /// Saves the configured user info to local preferences.
  static Future<void> savePersonInfo(String normalizedName, String displayName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPersonName, normalizedName);
    await prefs.setString(_keyPersonDisplay, displayName);
    // Initialize photo count for this person if not already set
    if (prefs.getInt('$_keyPhotoCountPrefix$normalizedName') == null) {
      await prefs.setInt('$_keyPhotoCountPrefix$normalizedName', 0);
    }
  }

  /// Gets the normalized active person name (e.g. "rahul_sharma").
  static Future<String?> getPersonName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPersonName);
  }

  /// Gets the original display name (e.g. "Rahul Sharma").
  static Future<String?> getPersonDisplay() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPersonDisplay);
  }

  /// Increments the local photo counter for a person and returns the new count.
  static Future<int> incrementPhotoCount(String normalizedName) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_keyPhotoCountPrefix$normalizedName';
    int current = prefs.getInt(key) ?? 0;
    current++;
    await prefs.setInt(key, current);
    return current;
  }

  /// Retrieves the current photo count for a person.
  static Future<int> getPhotoCount(String normalizedName) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_keyPhotoCountPrefix$normalizedName') ?? 0;
  }

  /// Clears local settings (useful for resetting or logging out during dev).
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
