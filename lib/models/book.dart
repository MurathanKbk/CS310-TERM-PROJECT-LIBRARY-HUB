enum BookStatus { available, borrowed}

class Book{
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.status,
    this.coverUrl,
    this.dueDate,
    this.expectedReturn,
});

  final String id;
  final String title;
  final String author;
  final BookStatus status;
  final String? coverUrl;
  final String? dueDate;
  final String? expectedReturn;

  bool get isAvailable => status == BookStatus.available;



  factory Book.fromMap(Map<String, dynamic> map, {required String id}){
    return Book(
      id: id,
      title: (map['title'] as String?) ?? 'Untitled',
      author: (map['author'] as String?) ?? 'Unknown author',
      status: map['status'] == 'borrowed'
        ? BookStatus.borrowed
        : BookStatus.available,
      coverUrl: map['coverUrl'] as String?,
      dueDate: map['dueDate'] as String?,
      expectedReturn: map['expectedReturn'] as String?,
    );
  }

  Map<String,dynamic> toMap() =>{
    'title' : title,
    'author' : author,
    'status' : status.name,
    'coverUrl' : coverUrl,
    'dueDate' : dueDate,
    'expectedReturn' : expectedReturn,
  };

}