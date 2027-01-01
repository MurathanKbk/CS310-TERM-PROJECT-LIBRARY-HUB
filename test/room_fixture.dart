import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:library_hub/core/theme/app_theme.dart';
import 'package:library_hub/data/mock_books.dart';
import 'package:library_hub/features/home/home_screen.dart';
import 'package:library_hub/models/book.dart';
import 'package:library_hub/models/borrowing.dart';
import 'package:library_hub/models/room.dart';
import 'package:library_hub/models/room_reservation.dart';
import 'package:library_hub/providers/auth_provider.dart';
import 'package:library_hub/providers/book_provider.dart';
import 'package:library_hub/providers/borrowing_provider.dart';
import 'package:library_hub/providers/follow_provider.dart';
import 'package:library_hub/providers/room_provider.dart';
import 'package:library_hub/providers/settings_provider.dart';
import 'package:library_hub/providers/theme_provider.dart';
import 'package:library_hub/services/book_service.dart';
import 'package:library_hub/services/borrowing_service.dart';
import 'package:library_hub/services/follow_service.dart';
import 'package:library_hub/services/room_service.dart';
import 'package:provider/provider.dart';

typedef Data = Map<String, dynamic>;

final testRooms = List.generate(
  4,
  (i) => Room(id: '${i + 1}', name: 'Study Room ${i + 1}'),
);

// Only the Firebase boundary is replaced. The real RoomService still performs
// ownership checks, writes, query filtering and conversion in these tests.
class TestStore extends Fake implements FirebaseFirestore {
  TestStore([List<RoomReservation> initial = const []]) {
    for (final room in testRooms) {
      docs['rooms/${room.id}'] = {'name': room.name};
    }
    for (final item in initial) {
      docs['room_reservations/${item.id}'] = item.toMap();
      (docs['rooms/${item.room.id}']!.putIfAbsent(
        'busy',
        () => <String, dynamic>{},
      ) as Data)[item.id] = item.slot
          .toMap();
    }
  }

  final docs = <String, Data>{};
  final changes = StreamController<void>.broadcast();
  int counter = 0;
  bool failWrites = false;
  bool failReads = false;
  bool fromCache = false;
  bool metadataRequested = true;
  bool pauseReads = false;

  @override
  CollectionReference<Data> collection(String collectionPath) =>
      _Collection(this, collectionPath);

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    if (failWrites) throw StateError('offline');
    final tx = _Transaction(this);
    final result = await transactionHandler(tx);
    for (final action in tx.writes) {
      action();
    }
    changes.add(null);
    return result;
  }
}

// Test-only stand-in for the sealed FlutterFire SDK interface.
// ignore: subtype_of_sealed_class
class _Collection extends Fake implements CollectionReference<Data> {
  _Collection(this.db, this.path, [this.uid]);
  final TestStore db;
  @override
  final String path;
  final String? uid;

  @override
  DocumentReference<Data> doc([String? path]) =>
      _Ref(this.path, path ?? 'new${++db.counter}');
  @override
  Query<Data> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    expect(field, 'userId');
    return _Collection(db, path, isEqualTo as String);
  }

  @override
  Stream<QuerySnapshot<Data>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) async* {
    db.metadataRequested &= includeMetadataChanges;
    if (db.failReads) throw StateError('read failed');
    _Query results() => _Query([
      for (final entry in db.docs.entries)
        if (entry.key.startsWith('$path/') &&
            (uid == null || entry.value['userId'] == uid))
          _Doc(entry.key.split('/').last, entry.value),
    ], db.fromCache);
    if (!db.pauseReads) yield results();
    await for (final _ in db.changes.stream) {
      yield results();
    }
  }
}

// Test-only stand-in for the sealed FlutterFire SDK interface.
// ignore: subtype_of_sealed_class
class _Doc extends Fake implements QueryDocumentSnapshot<Data> {
  _Doc(this.id, this.value);
  @override
  final String id;
  final Data value;
  @override
  Data data() => value;
}

class _Metadata extends Fake implements SnapshotMetadata {
  _Metadata(this.isFromCache);
  @override
  final bool isFromCache;
}

class _Query extends Fake implements QuerySnapshot<Data> {
  _Query(this.docs, bool fromCache) : metadata = _Metadata(fromCache);
  @override
  final SnapshotMetadata metadata;
  @override
  final List<QueryDocumentSnapshot<Data>> docs;
}

// Test-only stand-in for the sealed FlutterFire SDK interface.
// ignore: subtype_of_sealed_class
class _Ref extends Fake implements DocumentReference<Data> {
  _Ref(this.collectionName, this.id);
  final String collectionName;
  @override
  final String id;
  @override
  String get path => '$collectionName/$id';
}

class _Transaction extends Fake implements Transaction {
  _Transaction(this.db);
  final TestStore db;
  final writes = <void Function()>[];
  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async =>
      _Doc(documentReference.id, db.docs[documentReference.path] ?? {})
          as DocumentSnapshot<T>;
  @override
  Transaction set<T>(
    DocumentReference<T> documentReference,
    T data, [
    SetOptions? options,
  ]) {
    writes.add(() => db.docs[documentReference.path] = data as Data);
    return this;
  }

  @override
  Transaction update(
    DocumentReference documentReference,
    Map<Object, Object?> data,
  ) {
    writes.add(() {
      final doc = db.docs[documentReference.path]!;
      for (final entry in data.entries) {
        final key = entry.key as String;
        if (key.startsWith('busy.')) {
          final busy =
              doc.putIfAbsent('busy', () => <String, dynamic>{}) as Data;
          if (entry.value is FieldValue) {
            busy.remove(key.substring(5));
          } else {
            busy[key.substring(5)] = entry.value;
          }
        } else {
          doc[key] = entry.value;
        }
      }
    });
    return this;
  }

  @override
  Transaction delete(DocumentReference documentReference) {
    writes.add(() => db.docs.remove(documentReference.path));
    return this;
  }
}

class _Books extends Fake implements BookService {
  @override
  Future<List<Book>> fetchBooks() async => mockBooks.toList();
}

class _Follow extends Fake implements FollowService {}

class _Borrowings extends Fake implements BorrowingService {
  @override
  Future<List<Borrowing>> fetchBorrowings(String uid) async {
    final book = mockBooks.firstWhere((b) => !b.isAvailable);
    final now = DateTime.now();
    return [
      Borrowing(
        id: 'b1',
        bookId: book.id,
        bookTitle: book.title,
        bookAuthor: book.author,
        coverUrl: book.coverUrl,
        borrowedAt: now,
        pickupDate: now,
        dueDate: now.add(const Duration(days: 7)),
      ),
    ];
  }
}

class _Following extends FollowProvider {
  _Following() : super(_Follow());
  @override
  Future<void> load() async {}
}

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  bool isLoggedIn = false;
  @override
  String? get uid => isLoggedIn ? 'me' : null;
  @override
  Future<void> get ready => Future.value();
  @override
  bool get isLoading => false;
  @override
  String? get error => null;
  @override
  Null get profile => null;
  @override
  bool get isProfileFromCache => false;
  @override
  DateTime? get profileSavedAt => null;
  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    isLoggedIn = true;
    notifyListeners();
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget testApp(
  RoomProvider state, {
  ThemeMode mode = ThemeMode.light,
  Widget? app,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<RoomProvider>.value(value: state),
    ChangeNotifierProvider<BookProvider>(
      create: (_) => BookProvider(_Books())..loadBooks(),
    ),
    ChangeNotifierProvider<BorrowingProvider>(
      create: (_) => BorrowingProvider(_Borrowings())..load('me'),
    ),
    ChangeNotifierProvider<FollowProvider>(create: (_) => _Following()),
    ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
    ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
    ChangeNotifierProvider<SettingsProvider>(create: (_) => SettingsProvider()),
  ],
  child:
      app ??
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        home: const HomeScreen(),
      ),
);
RoomProvider setupRooms([List<RoomReservation> initial = const []]) {
  final db = TestStore(initial);
  final state = RoomProvider(RoomService(db))..load('me');
  addTearDown(() {
    state.dispose();
    db.changes.close();
  });
  return state;
}
