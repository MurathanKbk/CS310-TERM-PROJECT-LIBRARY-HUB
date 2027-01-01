import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:library_hub/features/rooms/rooms_screen.dart';
import 'package:library_hub/models/room.dart';
import 'package:library_hub/models/room_reservation.dart';
import 'package:library_hub/providers/room_provider.dart';
import 'package:library_hub/services/room_service.dart';

import 'room_fixture.dart';

void main() {
  final room = testRooms.first;
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day + 1, 10);
  final end = start.add(const Duration(hours: 2));
  final conflict = throwsA(isA<BookingException>());
  late TestStore db;
  late RoomService service;
  setUp(() {
    db = TestStore();
    service = RoomService(db);
  });
  tearDown(() => db.changes.close());

  test('Null, missing and malformed fields cannot crash a data screen', () {
    final partial = Room.fromMap({
      'name': null,
      'busy': {
        'a': null,
        'b': {'end': '?'},
      },
    }, id: '1');
    expect(partial.name, 'Study Room 1');
    expect(partial.busy, isEmpty);
    expect(
      RoomReservation.fromMap({
        'userId': null,
        'roomId': 4,
      }, id: 'broken').isValid,
      isFalse,
    );
    expect(RoomReservation.fromMap({}, id: 'x').isValid, isFalse);
    expect(Room.fromMap(room.toMap(), id: room.id).name, room.name);
  });

  test('Two hours allowed, past, zero and oversized intervals rejected', () {
    expect(RoomReservation.validate(room, start, end, now: now), isNull);
    expect(RoomReservation.validate(room, start, start, now: now), isNotNull);
    expect(
      RoomReservation.validate(
        room,
        start,
        end.add(const Duration(minutes: 1)),
        now: now,
      ),
      isNotNull,
    );
    expect(RoomReservation.validate(room, start, end, now: end), isNotNull);
  });

  test('Reopening reads the same record, slots expose no owner and a second user cannot change it', () async {
    final a = await service.save('A', room, start, end);
    final reopened = RoomService(db);
    final restored = (await reopened.watchMine('A').first).items.single;
    expect(restored.toMap(), a.toMap());
    expect((await reopened.watchMine('B').first).items, isEmpty);
    final publicRoom = (await reopened.watchRooms().first).items.first;
    expect(publicRoom.busy.keys, [a.id]);
    expect(publicRoom.toMap().toString(), isNot(contains('userId')));
    await expectLater(reopened.cancel('B', a), conflict);
    await expectLater(
      reopened.save('B', room, start, end, previous: a),
      conflict,
    );
    expect((await service.watchMine('A').first).items.length, 1);
  });

  test('Stale availability is rechecked, adjacent slots work, cancellation releases just one slot', () async {
    final a = await service.save('A', room, start, end);
    await expectLater(service.save('B', room, start, end), conflict);
    await expectLater(
      service.save(
        'B',
        room,
        start.subtract(const Duration(minutes: 30)),
        start.add(const Duration(minutes: 1)),
      ),
      conflict,
    );
    final b = await service.save(
      'B',
      room,
      end,
      end.add(const Duration(minutes: 30)),
    );
    await expectLater(
      service.save(
        'A',
        room,
        end,
        end.add(const Duration(minutes: 15)),
        previous: a,
      ),
      conflict,
    );
    await service.cancel('A', a);
    final next = (await service.watchRooms().first).items.first;
    expect(next.busy.keys, [b.id]);
    expect(next.overlaps(start, end), isFalse);
    await service.save('B', room, start, end);
    expect((await service.watchMine('B').first).items.length, 2);
  });

  test(
    'Updating keeps the document ID and prevents stale edits or deletion',
    () async {
      final a = await service.save('A', room, start, end);
      final edit = await service.save(
        'A',
        room,
        start.add(const Duration(minutes: 15)),
        end,
        previous: a,
      );
      expect(edit.id, a.id);
      await expectLater(service.cancel('A', a), conflict);
      await expectLater(
        service.save('A', room, start, end, previous: a),
        conflict,
      );
      expect(
        (await service.watchMine('A').first).items.single.startsAt,
        edit.startsAt,
      );
      await service.cancel('A', edit);
      expect((await service.watchMine('A').first).items, isEmpty);
      expect((await service.watchRooms().first).items.first.busy, isEmpty);
    },
  );

  test(
    'Provider refreshes after sign-out, user change and failed writes',
    () async {
      final state = RoomProvider(service);
      addTearDown(state.dispose);
      await service.save('A', room, start, end);
      state.load('A');
      await Future<void>.delayed(Duration.zero);
      final held = state.reservations.single;
      db.failWrites = true;
      await expectLater(state.cancel(held), conflict);
      expect(state.saving, isFalse);
      expect(state.reservations.single.id, held.id);
      state.load(null);
      expect(state.reservations, isEmpty);
      expect(state.rooms, isEmpty);
      state.load('B');
      await Future<void>.delayed(Duration.zero);
      expect(state.reservations, isEmpty);
      expect(state.rooms.first.busy, isNotEmpty);
      await expectLater(state.cancel(held), conflict);
      db.failWrites = false;
      await service.cancel('A', held);
      await Future<void>.delayed(Duration.zero);
      expect(state.rooms.first.busy, isEmpty);
    },
  );

  testWidgets('Loading, timeout, failed read, retry and empty collection', (
    tester,
  ) async {
    db.pauseReads = true;
    final state = RoomProvider(service)..load('A');
    addTearDown(state.dispose);
    await tester.pumpWidget(
      testApp(
        state,
        app: const MaterialApp(home: Scaffold(body: RoomsScreen())),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 16));
    expect(find.text('Try Again'), findsOneWidget);
    db.failReads = true;
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load'), findsOneWidget);
    db.failReads = false;
    db.pauseReads = false;
    db.docs.clear();
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();
    expect(find.text('No rooms found'), findsOneWidget);
  });
}
