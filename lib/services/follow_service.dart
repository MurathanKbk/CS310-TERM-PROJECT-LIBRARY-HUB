import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';


class FollowService {
  CollectionReference<Map<String,dynamic>> _col(String uid) =>
      FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('followed_books');


  Future<Set<String>> fetchFollowedIds(String uid) async{
    final snap = await _col(uid).get().timeout(const Duration(seconds:10));
    return snap.docs.map((d) => d.id).toSet();
  }

  Future<void>follow(String uid, String bookId) => _col(uid)
      .doc(bookId)
      .set({'followedAt': DateTime.now().toIso8601String()});

  Future<void>unfollow(String uid, String bookId) =>
      _col(uid).doc(bookId).delete();
}

