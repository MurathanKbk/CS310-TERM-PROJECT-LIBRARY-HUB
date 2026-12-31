import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A value read back from the device cache, with the time it was saved.
class CachedData {
  const CachedData(this.data, this.savedAt);

  final Map<String, dynamic> data;
  final DateTime savedAt;
}

/// Small JSON cache on the device (Shared Preferences) for data that
/// belongs to the signed-in user, so screens can show it without internet.
///
/// Every key is stored under one prefix, so [clearUserData] can remove all
/// of a user's cached data at logout. Use it for any per-user data, e.g.
/// `LocalCache.saveUserData('borrowings.$uid', {...})`.
class LocalCache {
  LocalCache._();

  static const _prefix = 'user_cache.';

  static Future<void> saveUserData(String key, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefix + key,
      jsonEncode({
        'savedAt': DateTime.now().toIso8601String(),
        'data': data,
      }),
    );
  }

  /// Returns null when nothing is saved or the saved value is unreadable.
  static Future<CachedData?> readUserData(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefix + key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return CachedData(
        Map<String, dynamic>.from(decoded['data'] as Map),
        DateTime.parse(decoded['savedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  /// Removes every user-specific cached value. Called at logout and after
  /// deleting the account, so the next user never sees the previous one's data.
  /// Device settings (language, theme, reminders) are kept.
  static Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith(_prefix));
    for (final key in keys.toList()) {
      await prefs.remove(key);
    }
  }
}
