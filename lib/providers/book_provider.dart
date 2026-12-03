import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../services/book_service.dart';

class BookProvider extends ChangeNotifier{
  BookProvider(this._service);

  final BookService _service;

  List<Book>_books = [];
  bool _isLoading = false;
  String? _error;

  List<Book> get books => _books;
  bool get isLoading => _isLoading;
  String? get error => _error;



  Book? bookById(String id){
    for(final book in _books){
      if(book.id == id) return book;
    }
    return null;
  }

  Future<void>loadBooks() async{
    _isLoading = true;
    _error = null;
    notifyListeners();

    try{
      _books = await _service.fetchBooks();
    } catch(e){
      _error = 'Could not load books. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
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