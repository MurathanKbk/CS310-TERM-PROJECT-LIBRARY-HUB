import 'room.dart';

class RoomReservation {
  const RoomReservation({
    required this.id,
    required this.room,
    required this.userId,
    required this.startsAt,
    required this.endsAt,
  });

  final String id;
  final Room room;
  final String userId;
  final DateTime startsAt;
  final DateTime endsAt;

  static const maxDuration = Duration(hours: 2);
  RoomSlot get slot => RoomSlot(startsAt, endsAt);

  factory RoomReservation.fromMap(
    Map<String, dynamic> data, {
    required String id,
  }) {
    final times = RoomSlot.fromMap(data);
    final fallback = DateTime.fromMillisecondsSinceEpoch(0);
    return RoomReservation(
      id: id,
      room: Room.fromMap({
        'name': data['roomName'],
      }, id: data['roomId'] is String ? data['roomId'] : ''),
      userId: data['userId'] is String ? data['userId'] : '',
      startsAt: times?.startsAt ?? fallback,
      endsAt: times?.endsAt ?? fallback,
    );
  }

  bool get isValid =>
      id.isNotEmpty &&
      userId.isNotEmpty &&
      room.id.isNotEmpty &&
      endsAt.isAfter(startsAt);

  Map<String, dynamic> toMap() => {
    'roomId': room.id,
    'roomName': room.name,
    'userId': userId,
    ...slot.toMap(),
  };

  static String? validate(
    Room room,
    DateTime start,
    DateTime end, {
    String? exceptId,
    required DateTime now,
  }) {
    if (!end.isAfter(start)) {
      return 'The end time must be after the start time.';
    }
    if (start.isBefore(now)) return 'Choose a start time in the future.';
    if (start.year != end.year ||
        start.month != end.month ||
        start.day != end.day) {
      return 'Choose a start and end time on the same day.';
    }
    if (end.difference(start) > maxDuration) {
      return 'The maximum booking length is two hours.';
    }
    if (room.overlaps(start, end, exceptId: exceptId)) {
      return 'This time overlaps another booking. Choose another time.';
    }
    return null;
  }
}
