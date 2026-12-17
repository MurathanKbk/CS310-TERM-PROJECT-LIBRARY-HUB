import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/features/home/home_screen.dart';
import 'package:library_hub/features/rooms/room_reservations_screen.dart';
import 'package:library_hub/models/room_reservation.dart';
import 'package:library_hub/providers/borrowing_provider.dart';
import 'package:library_hub/providers/room_provider.dart';
import 'package:library_hub/services/room_service.dart';
import 'package:provider/provider.dart';

import 'room_booking_flow_test.dart' show tapAndSettle;
import 'room_fixture.dart';

void main() {
  testWidgets(
    'Home rolls over at midnight and removes a finished booking without a database write',
    (tester) async {
      var time = DateTime(2030, 6, 5, 23, 59);
      final start = DateTime(2030, 6, 6, 0, 1);
      final end = DateTime(2030, 6, 6, 0, 16);
      final db = TestStore([
        RoomReservation(
          id: 'night',
          userId: 'me',
          room: testRooms.first,
          startsAt: start,
          endsAt: end,
        ),
      ]);
      final state = RoomProvider(RoomService(db), now: () => time)..load('me');
      addTearDown(() {
        state.dispose();
        db.changes.close();
      });
      await tester.pumpWidget(testApp(state));
      await tester.pumpAndSettle();
      expect(find.text('Upcoming room bookings'), findsOneWidget);
      time = DateTime(2030, 6, 6);
      await tester.pump(const Duration(minutes: 1));
      expect(find.text("Today's room booking"), findsOneWidget);
      expect(find.text('Room reminder'), findsOneWidget);
      await tapAndSettle(tester, find.text('Room reminder'));
      expect(find.text('Room booking'), findsOneWidget);
      time = end;
      await tester.pump(const Duration(minutes: 16));
      expect(find.text('Room booking'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(BookingTile), findsNothing);
      expect(find.text('No room bookings today.'), findsOneWidget);
      expect(state.reservations.single.id, 'night');
    },
  );

  testWidgets('Home lists live rooms even without a personal booking', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = TestStore()
      ..docs.clear()
      ..pauseReads = true;
    final state = RoomProvider(RoomService(db))..load('me');
    addTearDown(() {
      state.dispose();
      db.changes.close();
    });
    await tester.pumpWidget(testApp(state));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No rooms found'), findsNothing);
    await tester.pump(const Duration(seconds: 16));
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.text('Book reminder'), findsOneWidget);
    db.pauseReads = false;
    await tapAndSettle(tester, find.text('Try Again'));
    expect(find.text('No rooms found'), findsOneWidget);

    db.docs['rooms/quiet'] = {'name': 'Quiet Room'};
    db.changes.add(null);
    await tester.pumpAndSettle();
    expect(find.text('No rooms found'), findsNothing);
    expect(find.text('Quiet Room'), findsOneWidget);
    await tapAndSettle(tester, find.text('Quiet Room'));
    expect(find.text('Room Details'), findsOneWidget);
    expect(find.text('Reserve'), findsOneWidget);
  });

  testWidgets(
    'A future room reminder includes its date and clears on user change',
    (tester) async {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day + 1, 9);
      final state = setupRooms([
        RoomReservation(
          id: 'future',
          userId: 'me',
          room: testRooms.last,
          startsAt: start,
          endsAt: start.add(const Duration(hours: 1)),
        ),
      ]);
      await tester.pumpWidget(testApp(state));
      await tester.pumpAndSettle();
      final home = tester.element(find.byType(HomeScreen));
      await home.read<BorrowingProvider>().load(null);
      await tester.pumpAndSettle();
      final date = MaterialLocalizations.of(home).formatMediumDate(start);
      expect(find.text('Room reminder'), findsOneWidget);
      expect(
        find.text('${testRooms.last.name} · $date · 09:00 - 10:00'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Room reminder'));
      expect(find.text('Room booking'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      state.load('another');
      await tester.pumpAndSettle();
      expect(find.text('Room reminder'), findsNothing);
      expect(find.byType(BookingTile), findsNothing);
      expect(find.text(testRooms.last.name), findsOneWidget);
    },
  );

  testWidgets('Home shows future bookings, reschedules and cancellations', (
    tester,
  ) async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 10);
    final state = setupRooms();
    await tester.pumpWidget(testApp(state, mode: ThemeMode.dark));
    await tester.pumpAndSettle();
    final room = testRooms.first;
    final saved = await state.save(
      room,
      tomorrow,
      tomorrow.add(const Duration(hours: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Upcoming room bookings'), findsOneWidget);
    expect(find.byType(BookingTile), findsOneWidget);
    expect(find.textContaining('10:00 - 11:00'), findsOneWidget);
    expect(find.text('Book reminder'), findsOneWidget);

    await state.save(
      room,
      tomorrow.add(const Duration(hours: 2)),
      tomorrow.add(const Duration(hours: 3)),
      previous: saved,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('10:00 - 11:00'), findsNothing);
    expect(find.textContaining('12:00 - 13:00'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byTooltip('Cancel ${room.name} reservation'),
    );
    await tapAndSettle(tester, find.text('Confirm'));
    expect(find.byType(BookingTile), findsNothing);
    expect(find.text('Upcoming room bookings'), findsNothing);
    expect(find.text('No room bookings today.'), findsOneWidget);
  });

  testWidgets(
    'Home groups current and future bookings and excludes expired or unrelated records',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1, 10);
      RoomReservation booking(int index, DateTime start, {String uid = 'me'}) =>
          RoomReservation(
            id: '$index',
            room: testRooms[index],
            userId: uid,
            startsAt: start,
            endsAt: start.add(const Duration(hours: 1)),
          );
      final state = setupRooms([
        booking(0, tomorrow),
        booking(1, now),
        booking(2, now.subtract(const Duration(hours: 2))),
        booking(3, tomorrow, uid: 'another'),
      ]);
      await tester.pumpWidget(testApp(state));
      await tester.pumpAndSettle();
      expect(find.text("Today's room booking"), findsOneWidget);
      expect(find.text('Upcoming room bookings'), findsOneWidget);
      final tiles = tester.widgetList<BookingTile>(find.byType(BookingTile));
      expect(tiles.map((t) => t.booking.id), ['1', '0']);
      await tapAndSettle(tester, find.byType(BookingTile).last);
      expect(find.text('Reservation Details'), findsOneWidget);
      expect(find.text(testRooms.first.name), findsOneWidget);
    },
  );
}
