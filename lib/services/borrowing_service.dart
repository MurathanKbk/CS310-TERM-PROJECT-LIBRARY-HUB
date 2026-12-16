import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/borrowing.dart';

class BorrowingService {
  BorrowingService([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _timeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('borrowings');

  Future<List<Borrowing>> fetchBorrowings(String uid) async {
    final snap = await _col(uid).get().timeout(_timeout);
    return snap.docs
        .map((d) => Borrowing.fromMap(d.data(), id: d.id))
        .where((b) => b.isValid)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  Future<Borrowing> addBorrowing(String uid, Borrowing borrowing) async {
    final ref = _col(uid).doc();
    await ref.set(borrowing.toMap()).timeout(_timeout);
    return borrowing.copyWith(id: ref.id);
  }

  Future<void> updateDueDate(String uid, String id, DateTime dueDate) =>
      _col(uid)
          .doc(id)
          .update({'dueDate': dueDate.toIso8601String()})
          .timeout(_timeout);

  Future<void> deleteBorrowing(String uid, String id) =>
      _col(uid).doc(id).delete().timeout(_timeout);
}
