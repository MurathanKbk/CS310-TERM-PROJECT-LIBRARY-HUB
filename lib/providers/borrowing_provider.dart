import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/borrowing.dart';
import '../services/borrowing_service.dart';

class BorrowingProvider extends ChangeNotifier {
  BorrowingProvider(this._service);

  final BorrowingService _service;

  String? _uid;
  List<Borrowing> _items = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  List<Borrowing> get borrowings => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  bool hasBorrowed(String bookId) => _items.any((b) => b.bookId == bookId);

  Future<void> load(String? uid) async {
    _uid = uid;
    _items = [];
    _error = null;
    if (uid == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();
    try {
      final items = await _service.fetchBorrowings(uid);
      if (uid != _uid) return;
      _items = items;
    } catch (_) {
      if (uid != _uid) return;
      _error = 'Could not load your borrowings. Please try again.';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> retry() => load(_uid);

  Future<String?> borrow(Book book, DateTime pickupDate, int days) {
    return _write((uid) async {
      final record = Borrowing(
        id: '',
        bookId: book.id,
        bookTitle: book.title,
        bookAuthor: book.author,
        coverUrl: book.coverUrl,
        borrowedAt: DateTime.now(),
        pickupDate: pickupDate,
        dueDate: pickupDate.add(Duration(days: days)),
      );
      final saved = await _service.addBorrowing(uid, record);
      _items = [..._items, saved]
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    });
  }

  Future<String?> extend(Borrowing borrowing, int days) {
    return _write((uid) async {
      final due = borrowing.dueDate.add(Duration(days: days));
      await _service.updateDueDate(uid, borrowing.id, due);
      _items = _items
          .map((b) => b.id == borrowing.id ? b.copyWith(dueDate: due) : b)
          .toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    });
  }

  Future<String?> returnBook(Borrowing borrowing) {
    return _write((uid) async {
      await _service.deleteBorrowing(uid, borrowing.id);
      _items = _items.where((b) => b.id != borrowing.id).toList();
    });
  }

  Future<String?> _write(Future<void> Function(String uid) action) async {
    final uid = _uid;
    if (uid == null) return 'Please log in again.';
    _isSaving = true;
    notifyListeners();
    String? message;
    try {
      await action(uid);
    } catch (_) {
      message = 'Could not save. Check your connection and try again.';
    }
    _isSaving = false;
    notifyListeners();
    return message;
  }
}
