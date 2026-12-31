import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/local_cache.dart';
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
  DateTime? _profileSavedAt;
  bool _lastSaveQueued = false;
  final _ready = Completer<void>();

  bool get isLoggedIn => _user != null;
  String? get uid => _user?.uid;
  AppUser? get profile => _profile;
  bool get initialized => _initialized;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Set when the profile on screen came from the device cache because the
  /// server could not be reached. Null when the data is fresh.
  DateTime? get profileSavedAt => _profileSavedAt;
  bool get isProfileFromCache => _profileSavedAt != null;

  /// True when the last profile save was kept on the device to sync later.
  bool get lastSaveQueued => _lastSaveQueued;

  /// Completes after Firebase reports the saved session on app start.
  Future<void> get ready => _ready.future;

  static String _cacheKey(String uid) => 'profile.$uid';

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

  /// Loads the profile from Firestore. Without internet it shows the copy
  /// saved on the device and marks it as cached.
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
      _profileSavedAt = null;
      await LocalCache.saveUserData(_cacheKey(user.uid), _profile!.toMap());
    } catch (_) {
      final cached = await LocalCache.readUserData(_cacheKey(user.uid));
      if (cached != null) {
        _profile = AppUser.fromMap(cached.data, uid: user.uid);
        _profileSavedAt = cached.savedAt;
      } else {
        _error = 'Could not load your profile. Please try again.';
      }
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
      await LocalCache.saveUserData(_cacheKey(user.uid), profile.toMap());
      _user = user;
      _profile = profile;
      _profileSavedAt = null;
    });
  }

  Future<String?> signIn({required String email, required String password}) {
    return _guard(() async {
      _user = await _auth.signIn(email: email, password: password);
      await loadProfile();
    });
  }

  Future<String?> sendPasswordReset(String email) {
    return _guard(() => _auth.sendPasswordReset(email));
  }

  /// Signs out and clears everything cached for this user on the device.
  Future<void> signOut() async {
    await _auth.signOut();
    await LocalCache.clearUserData();
    _clearUser();
    notifyListeners();
  }

  /// Saves the profile. Offline the change is kept on the device and
  /// [lastSaveQueued] is set, so the screen can say it will sync later.
  Future<String?> updateProfile(AppUser updated) {
    _lastSaveQueued = false;
    return _guard(() async {
      try {
        await _users.updateUser(updated);
      } on PendingSyncException {
        _lastSaveQueued = true;
      }
      _profile = updated;
      await LocalCache.saveUserData(_cacheKey(updated.uid), updated.toMap());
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
      await LocalCache.clearUserData();
      _clearUser();
    });
  }

  void _clearUser() {
    _user = null;
    _profile = null;
    _profileSavedAt = null;
    _lastSaveQueued = false;
    _error = null;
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
    } on TimeoutException {
      message = 'No internet connection. Please try again.';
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
