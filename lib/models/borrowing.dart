import 'book.dart';

class Borrowing {
  const Borrowing({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.borrowedAt,
    required this.pickupDate,
    required this.dueDate,
    this.coverUrl,
  });

  final String id;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? coverUrl;
  final DateTime borrowedAt;
  final DateTime pickupDate;
  final DateTime dueDate;

  factory Borrowing.fromMap(Map<String, dynamic> map, {required String id}) {
    return Borrowing(
      id: id,
      bookId: (map['bookId'] as String?) ?? '',
      bookTitle: (map['bookTitle'] as String?) ?? 'Untitled',
      bookAuthor: (map['bookAuthor'] as String?) ?? 'Unknown author',
      coverUrl: map['coverUrl'] as String?,
      borrowedAt: _parseDate(map['borrowedAt']),
      pickupDate: _parseDate(map['pickupDate']),
      dueDate: _parseDate(map['dueDate']),
    );
  }

  Map<String, dynamic> toMap() => {
    'bookId': bookId,
    'bookTitle': bookTitle,
    'bookAuthor': bookAuthor,
    'coverUrl': coverUrl,
    'borrowedAt': borrowedAt.toIso8601String(),
    'pickupDate': pickupDate.toIso8601String(),
    'dueDate': dueDate.toIso8601String(),
  };

  Borrowing copyWith({String? id, DateTime? dueDate}) => Borrowing(
    id: id ?? this.id,
    bookId: bookId,
    bookTitle: bookTitle,
    bookAuthor: bookAuthor,
    coverUrl: coverUrl,
    borrowedAt: borrowedAt,
    pickupDate: pickupDate,
    dueDate: dueDate ?? this.dueDate,
  );

  bool get isValid => id.isNotEmpty && bookId.isNotEmpty;

  String get dueLabel => formatShortDate(dueDate);

  Book toBook() => Book(
    id: bookId,
    title: bookTitle,
    author: bookAuthor,
    status: BookStatus.borrowed,
    coverUrl: coverUrl,
    dueDate: dueLabel,
    expectedReturn: dueLabel,
  );

  static DateTime _parseDate(Object? value) {
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String formatShortDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]}';
}
