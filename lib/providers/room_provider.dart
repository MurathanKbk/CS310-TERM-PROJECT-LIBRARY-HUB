import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/room.dart';
import '../models/room_reservation.dart';
import '../services/room_service.dart';

class RoomProvider extends ChangeNotifier {
  RoomProvider(this._service);
  final RoomService _service;
  String? _uid;
  int _session = 0;
  StreamSubscription<List<Room>>? _roomEvents;
  StreamSubscription<List<RoomReservation>>? _bookingEvents;
  Timer? _timer;
  List<Room>? _rooms;
  List<RoomReservation>? _mine;
  String? _error;
  bool _saving = false;

  List<Room> get rooms => List.unmodifiable(_rooms ?? const <Room>[]);
  List<RoomReservation> get reservations =>
      List.unmodifiable(_mine ?? const <RoomReservation>[]);
  bool get isLoading =>
      _uid != null && _error == null && (_rooms == null || _mine == null);
  String? get error => _error;
  bool get saving => _saving;
  Room? roomById(String id) => rooms.where((r) => r.id == id).firstOrNull;
  RoomReservation? byId(String id) =>
      reservations.where((r) => r.id == id).firstOrNull;
  List<RoomReservation> upcomingReservations(DateTime now) =>
      reservations.where((r) => r.endsAt.isAfter(now)).toList();

  void _stop() {
    _session++;
    _timer?.cancel();
    // Either stream can fail while the other is being cancelled.
    unawaited(_cancel(_roomEvents));
    unawaited(_cancel(_bookingEvents));
    _roomEvents = null;
    _bookingEvents = null;
  }

  Future<void> _cancel(StreamSubscription<dynamic>? subscription) async {
    try {
      await subscription?.cancel();
    } catch (_) {
      // This session is already invalid. Never report it to the next user.
      debugPrint('A room listener closed with an error.');
    }
  }

  void retry() => load(_uid);

  void load(String? uid) {
    _stop();
    _uid = uid;
    _rooms = null;
    _mine = null;
    _error = null;
    _saving = false;
    notifyListeners();
    if (uid == null) return;
    final session = _session;
    void fail(Object error) {
      if (session != _session) return;
      _stop();
      _error =
          'Could not load room bookings. Check your connection and try again.';
      notifyListeners();
    }

    void changed() {
      if (!isLoading) _timer?.cancel();
      notifyListeners();
    }

    _timer = Timer(
      const Duration(seconds: 15),
      () => fail(TimeoutException('Rooms')),
    );
    try {
      _roomEvents = _service.watchRooms().listen((rooms) {
        if (session != _session) return;
        _rooms = rooms;
        changed();
      }, onError: fail);
      _bookingEvents = _service.watchMine(uid).listen((bookings) {
        if (session != _session) return;
        _mine = bookings.where((b) => b.userId == uid).toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
        changed();
      }, onError: fail);
    } catch (e) {
      fail(e);
    }
  }

  Future<T> _write<T>(Future<T> Function(String) action) async {
    final uid = _uid;
    if (uid == null || isLoading || _error != null || _saving) {
      throw const BookingException(
        'Room bookings are not ready. Please try again.',
      );
    }
    final session = _session;
    _saving = true;
    notifyListeners();
    try {
      final value = await action(uid);
      if (session != _session) throw const BookingException('Session changed.');
      return value;
    } on BookingException {
      rethrow;
    } catch (_) {
      throw const BookingException(
        'Could not save this change. Check your connection and try again.',
      );
    } finally {
      if (session == _session) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<RoomReservation> save(
    Room room,
    DateTime start,
    DateTime end, {
    RoomReservation? previous,
  }) => _write((uid) async {
    final active = roomById(room.id);
    if (active == null ||
        (previous != null &&
            (previous.userId != uid ||
                previous.room.id != room.id ||
                byId(previous.id) == null))) {
      throw const BookingException(
        'This room or reservation is no longer available.',
      );
    }
    final issue = RoomReservation.validate(
      active,
      start,
      end,
      exceptId: previous?.id,
      now: DateTime.now(),
    );
    if (issue != null) throw BookingException(issue);
    final session = _session;
    final saved = await _service.save(
      uid,
      active,
      start,
      end,
      previous: previous,
    );
    // A successful transaction can finish before the query stream emits.
    // Show the committed record immediately on the details route.
    if (session == _session) {
      _mine = [...reservations.where((r) => r.id != saved.id), saved]
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    }
    return saved;
  });

  Future<void> cancel(RoomReservation booking) => _write((uid) async {
    if (booking.userId != uid || byId(booking.id) == null) {
      throw const BookingException('This reservation is no longer available.');
    }
    final session = _session;
    await _service.cancel(uid, booking);
    if (session == _session) _mine?.removeWhere((r) => r.id == booking.id);
  });

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
