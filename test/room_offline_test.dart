import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/features/rooms/rooms_screen.dart';
import 'package:library_hub/providers/room_provider.dart';
import 'package:library_hub/services/room_service.dart';
import 'package:library_hub/models/room_reservation.dart';
import 'package:library_hub/models/room.dart';

import 'room_fixture.dart';

void main() {
  testWidgets('Cached rooms show a warning until the server responds', (
    tester,
  ) async {
    final db = TestStore()..fromCache = true;
    final state = RoomProvider(RoomService(db))..load('me');
    addTearDown(() {
      state.dispose();
      db.changes.close();
    });
    await tester.pumpWidget(
      testApp(state, app: const MaterialApp(home: RoomsScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Study Room 1'), findsOneWidget);
    expect(find.textContaining('out of date'), findsOneWidget);
    expect(db.metadataRequested, isTrue);
    db.fromCache = false;
    db.changes.add(null);
    await tester.pumpAndSettle();
    expect(find.textContaining('out of date'), findsNothing);
  });

  test('Offline changes leave the cached booking alone until a fresh snapshot arrives', () async {
    final room = testRooms.first;
    final start = DateTime.now().add(const Duration(days: 2));
    final date = DateTime(start.year, start.month, start.day, 12);
    final booking = RoomReservation(
      id: 'slot',
      room: room,
      userId: 'me',
      startsAt: date,
      endsAt: date.add(const Duration(hours: 1)),
    );
    final db = TestStore([booking])..fromCache = true;
    final state = RoomProvider(RoomService(db))..load('me');
    addTearDown(() {
      state.dispose();
      db.changes.close();
    });
    await Future<void>.delayed(Duration.zero);

    expect(state.reservations.single.id, 'slot');
    final offline = throwsA(
      isA<BookingException>().having(
        (e) => e.message,
        'message',
        contains('Reconnect'),
      ),
    );
    await expectLater(
      state.save(room, date, booking.endsAt, previous: booking),
      offline,
    );
    await expectLater(state.cancel(booking), offline);
    expect(state.saving, isFalse);
    expect(db.docs.containsKey('room_reservations/slot'), isTrue);

    db.fromCache = false;
    db.changes.add(null);
    await Future<void>.delayed(Duration.zero);
    await state.cancel(booking);
    await Future<void>.delayed(Duration.zero);
    expect(state.reservations, isEmpty);
    expect(state.rooms.first.busy, isEmpty);
  });

  test('Reopening offline filters private reservations by account', () async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day + 1, 9);
    final db = TestStore();
    addTearDown(db.changes.close);
    final saved = await RoomService(
      db,
    ).save('me', testRooms.first, start, start.add(const Duration(hours: 1)));
    db.fromCache = true;
    final state = RoomProvider(RoomService(db))..load('me');
    addTearDown(state.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(state.showingSavedData, isTrue);
    expect(state.reservations.single.id, saved.id);
    state.load(null);
    expect(state.reservations, isEmpty);
    expect(state.showingSavedData, isFalse);
    state.load('another');
    await Future<void>.delayed(Duration.zero);
    expect(state.reservations, isEmpty);
    expect(state.rooms.first.busy.containsKey(saved.id), isTrue);
  });

  test('A room with a missing name keeps its valid bookings', () {
    final room = Room.fromMap({
      'busy': {
        'first': {'start': 12000, 'end': 18000},
        'incomplete': {'start': 21000},
        'reversed': {'start': 29000, 'end': 24000},
      },
    }, id: '7');
    expect(room.name, 'Study Room 7');
    expect(room.busy.keys, ['first']);
    expect(room.busy['first']!.endsAt.millisecondsSinceEpoch, 18000);
  });
}
