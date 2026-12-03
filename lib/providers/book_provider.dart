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
}