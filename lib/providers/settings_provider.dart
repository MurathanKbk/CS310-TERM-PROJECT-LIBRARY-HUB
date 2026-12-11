import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences saved on the device with Shared Preferences.
/// (Dark mode is kept by ThemeProvider.)
class SettingsProvider extends ChangeNotifier {
  static const _languageKey = 'language';
  static const _remindersKey = 'due_date_reminders';

  static const languages = ['English', 'Türkçe'];

  String _language = languages.first;
  bool _dueReminders = true;

  String get language => _language;
  bool get dueReminders => _dueReminders;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_languageKey);
    _language = languages.contains(saved) ? saved! : languages.first;
    _dueReminders = prefs.getBool(_remindersKey) ?? true;
    notifyListeners();
  }

  Future<void> setLanguage(String value) async {
    if (!languages.contains(value)) return;
    _language = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, value);
  }

  Future<void> setDueReminders(bool value) async {
    _dueReminders = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_remindersKey, value);
  }
}
