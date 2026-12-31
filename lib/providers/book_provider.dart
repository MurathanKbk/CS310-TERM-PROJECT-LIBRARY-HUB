import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../services/book_service.dart';
import '../services/local_cache.dart';
import 'dart:async';

class BookProvider extends ChangeNotifier{
  BookProvider(this._service);

  final BookService _service;

  List<Book>_books = [];
  bool _isLoading = false;
  String? _error;
  DateTime? _savedAt;
  Timer? _retry;

  List<Book> get books => _books;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get savedAt => _savedAt;



  Book? bookById(String id){
    for(final book in _books){
      if(book.id == id) return book;
    }
    return null;
  }


  Future<void> loadBooks({bool silent = false}) async {
    _retry?.cancel();
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      _books = await _service.fetchBooks();
      _savedAt = null;
      _error = null;
      unawaited(_saveToCache());
    } catch (_) {
      final loaded = await _loadFromCache();
      _error = loaded ? null : 'Could not load books. Please try again.';
    }

    if (_savedAt != null || _error != null) {
      _retry = Timer(
        const Duration(seconds: 15),
            () => loadBooks(silent: true),
      );
    }

    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  Future<void> _saveToCache() async {
    try {
      await LocalCache.saveUserData('books', {
        'items': [
          for (final book in _books) {...book.toMap(), 'id': book.id},
        ],
      });
    } catch (_) {
    }
  }

  Future<bool> _loadFromCache() async {
    try {
      final cached = await LocalCache.readUserData('books');
      if (cached == null) return false;
      _books = [
        for (final item in cached.data['items'] as List)
          Book.fromMap(
            Map<String, dynamic>.from(item as Map),
            id: item['id'] as String,
          ),
      ];
      _savedAt = cached.savedAt;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setStatus(
      String id,
      BookStatus status, {
        String? dueDate,
      }) async {
    try {
      await _service.updateStatus(id, status, dueDate: dueDate);
      _books = _books
          .map((b) => b.id == id
          ? Book(
        id: b.id,
        title: b.title,
        author: b.author,
        status: status,
        coverUrl: b.coverUrl,
        dueDate: dueDate,
        expectedReturn: dueDate,
      )
          : b)
          .toList();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}