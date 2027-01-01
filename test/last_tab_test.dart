import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/features/shell/main_shell.dart';
import 'package:library_hub/services/last_tab.dart';
import 'package:library_hub/services/local_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'room_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('An absent, damaged or out-of-range tab opens Home', () async {
    const tab = LastTab('me');
    expect(await tab.load(4), 0);
    for (final value in [-1, 4, '2', null]) {
      await LocalCache.saveUserData('tab.me', {'index': value});
      expect(await tab.load(4), 0);
    }
    SharedPreferences.setMockInitialValues({'user_cache.tab.me': '{'});
    expect(await tab.load(4), 0);
  });

  test('The last tab is private and is cleared on logout', () async {
    await const LastTab('me').save(3);
    expect(await const LastTab('another').load(4), 0);
    expect(await const LastTab('me').load(4), 3);
    await LocalCache.clearUserData();
    expect(await const LastTab('me').load(4), 0);
  });

  testWidgets('The Rooms tab opens again after restarting the app', (
    tester,
  ) async {
    final rooms = setupRooms();
    Widget app() => testApp(
      rooms,
      app: const MaterialApp(home: MainShell(userId: 'me')),
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rooms'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    expect(find.text('Study Room 1'), findsOneWidget);
  });
}
