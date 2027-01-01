import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/features/rooms/room_booking_screen.dart';
import 'package:library_hub/features/rooms/room_reservations_screen.dart';
import 'package:library_hub/models/room.dart';
import 'package:library_hub/models/room_reservation.dart';

import 'room_fixture.dart';

void main() {
  final nextDay = DateTime.now().add(const Duration(days: 1));
  final start = DateTime(nextDay.year, nextDay.month, nextDay.day, 10);
  const room = Room(id: '1', name: 'Study Room 1');
  RoomReservation booking(Room r) => RoomReservation(
    id: 'r1',
    room: r,
    userId: 'me',
    startsAt: start,
    endsAt: start.add(const Duration(hours: 1)),
  );

  testWidgets('Two quick taps on Continue open only one confirmation', (
    tester,
  ) async {
    final existing = booking(room);
    final state = setupRooms([existing]);
    await tester.pumpWidget(
      testApp(
        state,
        app: MaterialApp(
          home: RoomBookingScreen(room: room, previous: existing),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final next = find.text('Continue');
    final point = tester.getCenter(next);
    await tester.tapAt(point);
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(state.reservations.single.id, existing.id);
  });

  testWidgets(
    'A long room name fits the cancellation dialog on a small screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final longRoom = Room(
        id: '1',
        name: 'Study Room 1 - ${'Library group study area ' * 6}',
      );
      final state = setupRooms([booking(longRoom)]);
      await tester.pumpWidget(
        testApp(
          state,
          app: const MaterialApp(home: MyRoomReservationsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byIcon(Icons.close));
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.textContaining('Cancel your booking for'),
      );
      expect(
        paragraph.size.height,
        greaterThanOrEqualTo(
          paragraph.getMaxIntrinsicHeight(paragraph.size.width) - 1,
        ),
      );
      await tester.tap(find.text('Keep Booking'));
      await tester.pumpAndSettle();
      expect(state.reservations, hasLength(1));
    },
  );

  testWidgets('The form rejects a missing date and an invalid time', (
    tester,
  ) async {
    final state = setupRooms();
    await tester.pumpWidget(
      testApp(
        state,
        app: const MaterialApp(home: RoomBookingScreen(room: room)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '25:30 - 27:00');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Select a reservation date.'), findsOneWidget);
    expect(find.text('Enter a time range like 17:00 - 19:00.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(state.reservations, isEmpty);
  });
}
