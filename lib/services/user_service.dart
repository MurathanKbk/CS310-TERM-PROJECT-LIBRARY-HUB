import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Thrown when a profile write could not reach the server in time.
/// Firestore keeps the write queued on the device and sends it when the
/// connection comes back, so the change is not lost.
class PendingSyncException implements Exception {
  const PendingSyncException();
}

/// Reads and writes user profiles in Firestore (users/{uid}).
class UserService {
  UserService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _readTimeout = Duration(seconds: 10);
  static const _writeTimeout = Duration(seconds: 8);

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  /// Reads the profile from the server. Without internet it falls back to
  /// Firestore's own copy on the device, if there is one.
  Future<AppUser?> fetchUser(String uid) async {
    DocumentSnapshot<Map<String, dynamic>> doc;
    try {
      doc = await _users.doc(uid).get().timeout(_readTimeout);
    } catch (_) {
      doc = await _users
          .doc(uid)
          .get(const GetOptions(source: Source.cache))
          .timeout(_readTimeout);
    }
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
    ).timeout(_writeTimeout);
  }

  /// Saves profile changes. Offline, a Firestore write only completes when
  /// the server confirms it, which used to keep the Save button spinning
  /// forever. Now it stops after a few seconds and throws
  /// [PendingSyncException]; the write stays queued and syncs later.
  Future<void> updateUser(AppUser user) async {
    try {
      await _users.doc(user.uid).set(
        {...user.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      ).timeout(_writeTimeout);
    } on TimeoutException {
      throw const PendingSyncException();
    }
  }

  /// Deletes the profile and the user's own sub-collections.
  /// Firestore does not delete sub-collections with their parent document,
  /// so each one is cleared first.
  Future<void> deleteUser(String uid) async {
    final userDoc = _users.doc(uid);
    final batch = _db.batch();
    for (final name in const ['followed_books', 'borrowings']) {
      final docs = await userDoc.collection(name).get().timeout(_readTimeout);
      for (final doc in docs.docs) {
        batch.delete(doc.reference);
      }
    }
    batch.delete(userDoc);
    await batch.commit().timeout(_writeTimeout);
  }
}
