import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/borrowing_provider.dart';
import '../../providers/follow_provider.dart';
import '../../providers/room_provider.dart';
import '../shell/main_shell.dart';
import 'login_screen.dart';
import '../../providers/book_provider.dart';

/// Reloads every provider that keeps per-user data.
/// The app starts before anyone is signed in, so after login or logout
/// these providers must load again for the new user.
/// Add your own provider's load() here (e.g. BorrowingProvider, RoomProvider).
Future<void> reloadUserData(BuildContext context) async {
  final uid = context.read<AuthProvider>().uid;
  if (uid != null) context.read<BookProvider>().loadBooks();
  context.read<RoomProvider>().load(uid);
  context.read<BorrowingProvider>().load(uid);
  await context.read<FollowProvider>().load();
}

/// Opens the main app and removes auth screens from the back stack.
void goToApp(BuildContext context) {
  final uid = context.read<AuthProvider>().uid;
  if (uid == null) return;
  reloadUserData(context);
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => MainShell(userId: uid)),
    (route) => false,
  );
}

/// Opens Login and removes every protected screen from the back stack,
/// so the back button cannot return to them after logout.
void goToLogin(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}
