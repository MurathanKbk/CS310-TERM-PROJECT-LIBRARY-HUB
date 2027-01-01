import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../models/room.dart';
import '../../models/room_reservation.dart';
import '../../providers/room_provider.dart';
import '../../services/room_service.dart';
import 'room_booking_format.dart';
import 'room_status.dart';

class RoomBookingScreen extends StatefulWidget {
  const RoomBookingScreen({super.key, required this.room, this.previous});

  final Room room;
  final RoomReservation? previous;

  @override
  State<RoomBookingScreen> createState() => _RoomBookingScreenState();
}

class _RoomBookingScreenState extends State<RoomBookingScreen> {
  static final _interval = RegExp(
    r'^([01]?\d|2[0-3]):([0-5]\d)\s*[-–]\s*([01]?\d|2[0-3]):([0-5]\d)$',
  );

  final _dateText = TextEditingController();
  final _timeText = TextEditingController();
  DateTime? _date;
  String? _dateError;
  String? _timeError;

  bool _initialized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final previous = widget.previous;
    if (!_initialized && previous != null) {
      _date = DateUtils.dateOnly(previous.startsAt);
      _dateText.text = MaterialLocalizations.of(context)
          .formatMediumDate(_date!);
      _timeText.text = formatRoomTimeRange(
        context,
        previous.startsAt,
        previous.endsAt,
      );
    }
    _initialized = true;
  }

  @override
  void dispose() {
    _dateText.dispose();
    _timeText.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = _date;
    final selected = await showDatePicker(
      context: context,
      initialDate: current != null && !current.isBefore(today)
          ? current
          : today,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _date = selected;
      _dateText.text = MaterialLocalizations.of(context)
          .formatMediumDate(selected);
      _dateError = null;
      _timeError = null;
    });
  }

  Future<void> _continueBooking() async {
    final state = context.read<RoomProvider>();
    final room = state.roomById(widget.room.id);
    if (room == null || state.saving) return;
    final date = _date;
    final now = DateTime.now();
    final match = _interval.firstMatch(_timeText.text.trim());
    String? dateError;
    String? timeError;

    if (date == null) {
      dateError = 'Select a reservation date.';
    } else if (date.isBefore(DateUtils.dateOnly(now))) {
      dateError = 'Choose today or a future date.';
    } else if (room.bookedAllDay(date, exceptId: widget.previous?.id)) {
      dateError = 'This room is booked all day. Choose another date.';
    }

    if (match == null) {
      timeError = 'Enter a time range like 17:00 - 19:00.';
    }
    if (dateError != null ||
        timeError != null ||
        date == null ||
        match == null) {
      setState(() {
        _dateError = dateError;
        _timeError = timeError;
      });
      return;
    }

    final start = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(match[1]!),
      int.parse(match[2]!),
    );
    final end = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(match[3]!),
      int.parse(match[4]!),
    );
    timeError = RoomReservation.validate(
      room,
      start,
      end,
      now: now,
      exceptId: widget.previous?.id,
    );
    setState(() {
      _dateError = null;
      _timeError = timeError;
    });
    if (timeError != null) return;

    FocusScope.of(context).unfocus();
    final localizations = MaterialLocalizations.of(context);
    final timeRange = formatRoomTimeRange(context, start, end);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          widget.previous == null ? 'Confirm Reservation' : 'Confirm Changes',
          style: AppTextStyles.heading,
        ),
        content: Text(
          '${room.name}\n${localizations.formatMediumDate(date)}\n$timeRange',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.secondary,
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      final result = await state.save(
        room,
        start,
        end,
        previous: widget.previous,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.previous == null
                  ? 'Room reserved.'
                  : 'Reservation updated.',
            ),
          ),
        );
      Navigator.pop<RoomReservation>(context, result);
    } on BookingException catch (e) {
      if (mounted) setState(() => _timeError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RoomProvider>();
    final current = state.roomById(widget.room.id);
    final busy =
        current?.busy.entries
            .where(
              (e) =>
                  e.key != widget.previous?.id &&
                  DateUtils.isSameDay(e.value.startsAt, _date) &&
                  e.value.endsAt.isAfter(DateTime.now()),
            )
            .map((e) => e.value)
            .toList() ??
        [];
    busy.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.previous == null ? 'Reserve Room' : 'Edit Reservation',
          style: AppTextStyles.heading,
        ),
      ),
      body: SafeArea(
        top: false,
        child: state.isLoading || state.error != null
            ? const RoomStatus()
            : current == null
            ? const Center(child: Text('Room no longer available.'))
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  const RoomCacheNotice(),
                  Text(current.name, style: AppTextStyles.title),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Reservation Date',
                    hint: 'Select a date',
                    controller: _dateText,
                    readOnly: true,
                    onTap: state.saving ? null : _pickDate,
                    errorText: _dateError,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Time Interval',
                    hint: '17:00 - 19:00',
                    controller: _timeText,
                    errorText: _timeError,
                    onChanged: (_) => setState(() => _timeError = null),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_date != null) ...[
                    Text(
                      busy.isEmpty
                          ? 'No other bookings for this date.'
                          : 'Already booked',
                      style: AppTextStyles.body,
                    ),
                    for (final slot in busy)
                      Text(
                        formatRoomTimeRange(
                          context,
                          slot.startsAt,
                          slot.endsAt,
                        ),
                        style: AppTextStyles.body,
                      ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppButton(
                    label: state.saving ? 'Saving...' : 'Continue',
                    onPressed: state.saving ? null : _continueBooking,
                  ),
                ],
              ),
      ),
    );
  }
}
