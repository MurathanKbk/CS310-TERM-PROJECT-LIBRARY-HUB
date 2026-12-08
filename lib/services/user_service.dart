import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Reads and writes user profiles in Firestore (users/{uid}).
class UserService {
  final CollectionReference<Map<String, dynamic>> _users =
      FirebaseFirestore.instance.collection('users');

  Future<AppUser?> fetchUser(String uid) async {
    final doc = await _users.doc(uid).get().timeout(const Duration(seconds: 10));
    final data = doc.data();
    if (data == null) return null;
    return AppUser.fromMap(data, uid: uid);
  }

  /// Creates the profile right after sign-up.
  /// merge: true keeps sub-collections like followed_books untouched.
  Future<void> createUser(AppUser user) {
    return _users.doc(user.uid).set(
      {...user.toMap(), 'createdAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  Future<void> updateUser(AppUser user) {
    return _users.doc(user.uid).set(
      {...user.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }
}
