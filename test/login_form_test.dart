import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/features/auth/login_screen.dart';
import 'package:library_hub/providers/auth_provider.dart';
import 'package:library_hub/providers/settings_provider.dart';
import 'package:provider/provider.dart';

/// Stands in for AuthProvider so the test never talks to Firebase.
class _FakeAuth extends ChangeNotifier implements AuthProvider {
  _FakeAuth({this.signInError});

  /// What signIn returns: null = success, otherwise the error message.
  final String? signInError;
  int signInCalls = 0;

  @override
  bool get isLoading => false;

  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    return signInError;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(AuthProvider auth, {Locale locale = const Locale('en')}) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: auth,
    child: MaterialApp(
      locale: locale,
      supportedLocales: SettingsProvider.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const LoginScreen(),
    ),
  );
}

Future<void> _tapLogin(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Widget tests: the login form shows inline errors and does not call
/// Firebase when the input is invalid.
void main() {
  testWidgets('empty form shows inline errors and does not sign in',
      (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_app(auth));

    await _tapLogin(tester, 'Log in');

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(auth.signInCalls, 0);
  });

  testWidgets('invalid email shows an error', (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_app(auth));

    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'not-an-email');
    await tester.enterText(fields.last, 'password123');
    await _tapLogin(tester, 'Log in');

    expect(find.text('Please enter a valid email'), findsOneWidget);
    expect(auth.signInCalls, 0);
  });

  testWidgets('a Firebase error is shown in a SnackBar', (tester) async {
    final auth = _FakeAuth(signInError: 'Email or password is incorrect.');
    await tester.pumpWidget(_app(auth));

    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'student@sabanciuniv.edu');
    await tester.enterText(fields.last, 'wrong-password');
    await _tapLogin(tester, 'Log in');

    expect(auth.signInCalls, 1);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  testWidgets('errors are shown in Turkish when the language is Turkish',
      (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_app(auth, locale: const Locale('tr')));

    await _tapLogin(tester, 'Giriş yap');

    expect(find.text('E-posta gerekli'), findsOneWidget);
    expect(find.text('Şifre gerekli'), findsOneWidget);
    expect(auth.signInCalls, 0);
  });
}
