import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/mock_books.dart';
import '../models/book.dart';

class BookService {
  final CollectionReference<Map<String,dynamic>> _books =
      FirebaseFirestore.instance.collection('books');

  Future<List<Book>> fetchBooks() async{
    final snapshot = await _books
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 10));
    return snapshot.docs
        .map((doc) => Book.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  Future<void> seedBooks() async{
    final batch = FirebaseFirestore.instance.batch();
    for(final book in mockBooks){
      batch.set(_books.doc(book.id), book.toMap());
    }
    await batch.commit();
  }

  Future<void> updateStatus(String id, BookStatus status, {String? dueDate,}){
    return _books.doc(id).update({
      'status' : status.name,
      'dueDate' : dueDate,
      'expectedReturn' : dueDate,
    });

  }
}