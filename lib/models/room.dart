// The public room document contains times, never the identity of a student.
class RoomSlot {
  const RoomSlot(this.startsAt, this.endsAt);

  final DateTime startsAt;
  final DateTime endsAt;

  bool overlaps(DateTime start, DateTime end) =>
      startsAt.isBefore(end) && endsAt.isAfter(start);

  static RoomSlot? fromMap(Object? value) {
    if (value is! Map) return null;
    final start = value['start'];
    final end = value['end'];
    if (start is! int ||
        end is! int ||
        start < 0 ||
        end <= start ||
        end > 8640000000000000) {
      return null;
    }
    return RoomSlot(
      DateTime.fromMillisecondsSinceEpoch(start),
      DateTime.fromMillisecondsSinceEpoch(end),
    );
  }

  Map<String, int> toMap() => {
    'start': startsAt.millisecondsSinceEpoch,
    'end': endsAt.millisecondsSinceEpoch,
  };
}

class Room {
  const Room({required this.id, required this.name, this.busy = const {}});

  final String id;
  final String name;
  final Map<String, RoomSlot> busy;

  factory Room.fromMap(Map<String, dynamic> data, {required String id}) {
    final name = data['name'];
    final slots = <String, RoomSlot>{};
    final raw = data['busy'];
    if (raw is Map) {
      for (final entry in raw.entries) {
        final slot = RoomSlot.fromMap(entry.value);
        if (slot != null && entry.key is String) slots[entry.key] = slot;
      }
    }
    return Room(
      id: id,
      name: name is String && name.trim().isNotEmpty ? name : 'Study Room $id',
      busy: Map.unmodifiable(slots),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'busy': busy.map((id, slot) => MapEntry(id, slot.toMap())),
  };

  bool overlaps(DateTime start, DateTime end, {String? exceptId}) => busy
      .entries
      .any((e) => e.key != exceptId && e.value.overlaps(start, end));

  bool scheduledToday(DateTime now) =>
      overlaps(now, DateTime(now.year, now.month, now.day + 1));

  bool bookedAllDay(DateTime date, {String? exceptId}) {
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day + 1);
    return busy.entries.any(
      (e) =>
          e.key != exceptId &&
          !e.value.startsAt.isAfter(start) &&
          !e.value.endsAt.isBefore(end),
    );
  }
}
