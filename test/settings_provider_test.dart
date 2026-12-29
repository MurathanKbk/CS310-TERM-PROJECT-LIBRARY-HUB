import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Unit tests: SettingsProvider saves preferences with Shared Preferences
/// and a new provider (= the app opened again) restores them.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts in English with due date reminders on', () async {
    final settings = SettingsProvider();
    await settings.load();

    expect(settings.language, 'English');
    expect(settings.locale, const Locale('en'));
    expect(settings.dueReminders, isTrue);
  });

  test('saved language and reminders are restored after restart', () async {
    final first = SettingsProvider();
    await first.load();
    await first.setLanguage('Türkçe');
    await first.setDueReminders(false);

    // A new provider reads the values back from the device.
    final second = SettingsProvider();
    await second.load();

    expect(second.language, 'Türkçe');
    expect(second.locale, const Locale('tr'));
    expect(second.dueReminders, isFalse);
  });

  test('an unknown saved language falls back to English', () async {
    SharedPreferences.setMockInitialValues({
      SettingsProvider.languageKey: 'Deutsch',
    });
    final settings = SettingsProvider();
    await settings.load();

    expect(settings.language, 'English');
  });

  test('unsupported languages are not saved', () async {
    final settings = SettingsProvider();
    await settings.load();
    await settings.setLanguage('Deutsch');

    final prefs = await SharedPreferences.getInstance();
    expect(settings.language, 'English');
    expect(prefs.getString(SettingsProvider.languageKey), isNull);
  });

  test('changing a setting notifies listening screens', () async {
    final settings = SettingsProvider();
    await settings.load();
    var notified = 0;
    settings.addListener(() => notified++);

    await settings.setDueReminders(false);

    expect(notified, 1);
  });
}
