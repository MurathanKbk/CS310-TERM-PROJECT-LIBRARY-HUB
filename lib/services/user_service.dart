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

  /// Deletes the profile and the user's own sub-collections.
  /// Firestore does not delete sub-collections with their parent document,
  /// so each one is cleared first.
  Future<void> deleteUser(String uid) async {
    final userDoc = _users.doc(uid);
    final batch = FirebaseFirestore.instance.batch();
    for (final name in const ['followed_books', 'borrowings']) {
      final docs = await userDoc
          .collection(name)
          .get()
          .timeout(const Duration(seconds: 10));
      for (final doc in docs.docs) {
        batch.delete(doc.reference);
      }
    }
    batch.delete(userDoc);
    await batch.commit();
  }
}
