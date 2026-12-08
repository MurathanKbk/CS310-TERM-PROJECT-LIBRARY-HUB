import 'package:firebase_auth/firebase_auth.dart';

/// Error with a message that can be shown to the user as it is.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The only place that talks to Firebase Authentication.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  /// Emits the signed-in user, or null after sign-out.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<User> signUp({required String email, required String password}) {
    return _run(() async {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return result.user!;
    });
  }

  Future<User> signIn({required String email, required String password}) {
    return _run(() async {
      final result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return result.user!;
    });
  }

  Future<void> signOut() => _auth.signOut();

  /// Firebase asks for a recent login before a password change,
  /// so the user is re-authenticated with the current password first.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(() async {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        throw const AuthException('Please log in again.');
      }
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    });
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 15));
    } on FirebaseAuthException catch (e) {
      throw AuthException(messageFor(e.code));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Something went wrong. Check your connection and try again.',
      );
    }
  }

  /// Turns Firebase error codes into clear text for the user.
  static String messageFor(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Email or password is incorrect.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 8 characters.';
      case 'invalid-email':
        return 'Please enter a valid email.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'requires-recent-login':
        return 'Please log in again to change your password.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
