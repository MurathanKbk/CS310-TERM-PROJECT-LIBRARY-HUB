import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/features/books/books_screen.dart';
import 'package:library_hub/models/book.dart';
import 'package:library_hub/providers/book_provider.dart';
import 'package:library_hub/services/book_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _EmptyBooks extends Fake implements BookService {
  @override
  Future<List<Book>> fetchBooks() async => [];
}

void main() {
  testWidgets('empty book list shows a message', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => BookProvider(_EmptyBooks())..loadBooks(),
        child: const MaterialApp(home: BooksScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No books found'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}