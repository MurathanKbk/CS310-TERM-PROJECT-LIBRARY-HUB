import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/room.dart';
import '../models/room_reservation.dart';

class BookingException implements Exception {
  const BookingException(this.message);
  final String message;
}

class RoomService {
  RoomService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('rooms');
  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('room_reservations');

  Stream<({List<Room> items, bool cached})> watchRooms() =>
      _rooms.snapshots(includeMetadataChanges: true).map((snapshot) {
        final rooms =
            snapshot.docs
                .map((doc) => Room.fromMap(doc.data(), id: doc.id))
                .toList()
              ..sort((a, b) => a.name.compareTo(b.name));
        return (items: rooms, cached: snapshot.metadata.isFromCache);
      });

  Stream<({List<RoomReservation> items, bool cached})> watchMine(String uid) =>
      _bookings
          .where('userId', isEqualTo: uid)
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) {
            final bookings =
                snapshot.docs
                    .map((d) => RoomReservation.fromMap(d.data(), id: d.id))
                    .where((r) => r.isValid && r.userId == uid)
                    .toList()
                  ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
            return (items: bookings, cached: snapshot.metadata.isFromCache);
          });

  // A room is the common lock for all users competing for its time slots.
  // Firestore retries the entire check if a second device writes first.
  Future<RoomReservation> save(
    String uid,
    Room room,
    DateTime start,
    DateTime end, {
    RoomReservation? previous,
  }) {
    final ref = _bookings.doc(previous?.id);
    final roomRef = _rooms.doc(room.id);
    return _db.runTransaction((tx) async {
      final data = (await tx.get(roomRef)).data();
      if (data == null) {
        throw const BookingException('This room no longer exists.');
      }
      final latest = Room.fromMap(data, id: room.id);
      if (previous != null) {
        _checkOwner((await tx.get(ref)).data(), uid, previous, room.id);
      }
      final error = RoomReservation.validate(
        latest,
        start,
        end,
        exceptId: previous?.id,
        now: DateTime.now(),
      );
      if (error != null) throw BookingException(error);
      final booking = RoomReservation(
        id: ref.id,
        room: Room(id: latest.id, name: latest.name),
        userId: uid,
        startsAt: start,
        endsAt: end,
      );
      tx.update(roomRef, {
        'busy.${ref.id}': booking.slot.toMap(),
        'lastChange': ref.id,
      });
      if (previous == null) {
        tx.set(ref, {
          ...booking.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        tx.update(ref, booking.toMap());
      }
      return booking;
    }, timeout: const Duration(seconds: 15));
  }

  Future<void> cancel(String uid, RoomReservation booking) {
    final ref = _bookings.doc(booking.id);
    final roomRef = _rooms.doc(booking.room.id);
    return _db.runTransaction<void>((tx) async {
      _checkOwner((await tx.get(ref)).data(), uid, booking, booking.room.id);
      tx.update(roomRef, {
        'busy.${booking.id}': FieldValue.delete(),
        'lastChange': booking.id,
      });
      tx.delete(ref);
    }, timeout: const Duration(seconds: 15));
  }

  void _checkOwner(
    Map<String, dynamic>? data,
    String uid,
    RoomReservation previous,
    String roomId,
  ) {
    if (data == null ||
        data['userId'] != uid ||
        data['roomId'] != roomId ||
        data['start'] != previous.startsAt.millisecondsSinceEpoch ||
        data['end'] != previous.endsAt.millisecondsSinceEpoch) {
      throw const BookingException(
        'The booking has changed. Please reopen it.',
      );
    }
  }
}
