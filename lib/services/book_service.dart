import '../data/mock_books.dart';
import '../models/book.dart';

class BookService {
  Future<List<Book>> fetchBooks() async{
    await Future.delayed(const Duration(milliseconds: 800));
    return mockBooks.toList();
  }
}