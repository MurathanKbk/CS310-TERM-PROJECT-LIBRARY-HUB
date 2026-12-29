import 'package:flutter/material.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/splash_screen.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/book_provider.dart';
import 'providers/borrowing_provider.dart';
import 'providers/follow_provider.dart';
import 'providers/room_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/theme_provider.dart';
import 'services/auth_service.dart';
import 'services/book_service.dart';
import 'services/borrowing_service.dart';
import 'services/follow_service.dart';
import 'services/room_service.dart';
import 'services/user_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RoomProvider(RoomService())),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthService(), UserService()),
        ),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
        ChangeNotifierProvider(
          create: (_) => BookProvider(BookService())..loadBooks(),
        ),
        ChangeNotifierProvider(
          create: (_) => BorrowingProvider(BorrowingService()),
        ),
        ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
        ChangeNotifierProvider(
          create: (_) => FollowProvider(FollowService())..load(),
        ),
      ],
      child: const LibraryHubApp(),
    ),
  );
}

class LibraryHubApp extends StatelessWidget {
  const LibraryHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LibraryHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: context.watch<ThemeProvider>().mode,
      // Language from Profile > Language (SettingsProvider). Material
      // widgets, dates and our own texts (context.tr) follow it.
      locale: context.watch<SettingsProvider>().locale,
      supportedLocales: SettingsProvider.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }
}
