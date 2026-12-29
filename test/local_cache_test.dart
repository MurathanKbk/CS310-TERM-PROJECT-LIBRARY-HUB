import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/providers/settings_provider.dart';
import 'package:library_hub/services/local_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Unit tests: the profile cache works offline and is cleared at logout.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('saved profile data is read back with its save time', () async {
    final before = DateTime.now();
    await LocalCache.saveUserData('profile.u1', {'fullName': 'Hasan'});

    final cached = await LocalCache.readUserData('profile.u1');

    expect(cached, isNotNull);
    expect(cached!.data['fullName'], 'Hasan');
    expect(cached.savedAt.isBefore(before), isFalse);
  });

  test('nothing saved returns null', () async {
    expect(await LocalCache.readUserData('profile.missing'), isNull);
  });

  test('logout clears user data but keeps device settings', () async {
    final settings = SettingsProvider();
    await settings.load();
    await settings.setLanguage('Türkçe');
    await LocalCache.saveUserData('profile.u1', {'fullName': 'Hasan'});

    await LocalCache.clearUserData();

    expect(await LocalCache.readUserData('profile.u1'), isNull);
    final restored = SettingsProvider();
    await restored.load();
    expect(restored.language, 'Türkçe');
  });
}
