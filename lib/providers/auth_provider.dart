import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

/// Holds who is signed in and their profile. Screens read it with
/// `context.watch<AuthProvider>()` and call its methods with `context.read`.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._users) {
    _subscription = _auth.authStateChanges().listen(_onAuthChanged);
  }

  final AuthService _auth;
  final UserService _users;
  StreamSubscription<User?>? _subscription;

  User? _user;
  AppUser? _profile;
  bool _initialized = false;
  bool _isLoading = false;
  String? _error;
  final _ready = Completer<void>();

  bool get isLoggedIn => _user != null;
  String? get uid => _user?.uid;
  AppUser? get profile => _profile;
  bool get initialized => _initialized;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Completes after Firebase reports the saved session on app start.
  Future<void> get ready => _ready.future;

  Future<void> _onAuthChanged(User? user) async {
    _user = user;
    if (user == null) {
      _profile = null;
    } else if (!_initialized) {
      // First event on app start = a saved session: load its profile.
      // Sign in and sign up load the profile themselves, so later events
      // do not (this also avoids a race with the sign-up profile write).
      await loadProfile();
    }
    _initialized = true;
    if (!_ready.isCompleted) _ready.complete();
    notifyListeners();
  }

  Future<void> loadProfile() async {
    final user = _user;
    if (user == null) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final saved = await _users.fetchUser(user.uid);
      if (saved != null) {
        _profile = saved;
      } else {
        // Older accounts may have no profile document yet: create one.
        _profile = AppUser(
          uid: user.uid,
          fullName: '',
          email: user.email ?? '',
          studentId: '',
          phone: '',
        );
        await _users.createUser(_profile!);
      }
    } catch (_) {
      _error = 'Could not load your profile. Please try again.';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Returns null on success, otherwise a message to show.
  Future<String?> signUp({
    required String fullName,
    required String email,
    required String studentId,
    required String password,
  }) {
    return _guard(() async {
      final user = await _auth.signUp(email: email, password: password);
      final profile = AppUser(
        uid: user.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        studentId: studentId.trim(),
        phone: '',
      );
      await _users.createUser(profile);
      _user = user;
      _profile = profile;
    });
  }

  Future<String?> signIn({required String email, required String password}) {
    return _guard(() async {
      _user = await _auth.signIn(email: email, password: password);
      await loadProfile();
    });
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _user = null;
    _profile = null;
    notifyListeners();
  }

  Future<String?> updateProfile(AppUser updated) {
    return _guard(() async {
      await _users.updateUser(updated);
      _profile = updated;
    });
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(() => _auth.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ));
  }

  /// Deletes the account: checks the password, removes the Firestore
  /// profile while still signed in, then deletes the Firebase Auth user.
  Future<String?> deleteAccount(String currentPassword) {
    return _guard(() async {
      final uid = _user?.uid;
      if (uid == null) throw const AuthException('Please log in again.');
      await _auth.reauthenticate(currentPassword);
      await _users.deleteUser(uid);
      await _auth.deleteCurrentUser();
      _user = null;
      _profile = null;
    });
  }

  Future<String?> _guard(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    String? message;
    try {
      await action();
    } on AuthException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Something went wrong. Please try again.';
    }
    _isLoading = false;
    notifyListeners();
    return message;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
