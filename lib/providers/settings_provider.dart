import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences saved on the device with Shared Preferences.
/// (Dark mode is kept by ThemeProvider.)
///
/// - [locale] drives MaterialApp's language (see main.dart).
/// - [dueReminders] decides whether book due-date reminders appear on
///   Home and in Notifications.
class SettingsProvider extends ChangeNotifier {
  static const languageKey = 'language';
  static const remindersKey = 'due_date_reminders';

  static const languages = ['English', 'Türkçe'];
  static const _localeCodes = {'English': 'en', 'Türkçe': 'tr'};
  static const supportedLocales = [Locale('en'), Locale('tr')];

  String _language = languages.first;
  bool _dueReminders = true;

  String get language => _language;
  bool get dueReminders => _dueReminders;
  Locale get locale => Locale(_localeCodes[_language]!);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(languageKey);
    _language = languages.contains(saved) ? saved! : languages.first;
    _dueReminders = prefs.getBool(remindersKey) ?? true;
    notifyListeners();
  }

  Future<void> setLanguage(String value) async {
    if (!languages.contains(value)) return;
    _language = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(languageKey, value);
  }

  Future<void> setDueReminders(bool value) async {
    _dueReminders = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(remindersKey, value);
  }
}
