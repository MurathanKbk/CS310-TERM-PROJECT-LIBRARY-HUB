import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/network_cover.dart';
import '../../models/room_reservation.dart';
import '../../providers/room_provider.dart';
import '../../services/room_service.dart';
import 'room_booking_format.dart';
import 'room_booking_screen.dart';
import 'room_reservation_card.dart';
import 'room_status.dart';

Future<bool> confirmRoomCancellation(
  BuildContext context,
  RoomReservation reservation,
) async {
  final state = context.read<RoomProvider>();
  if (state.saving) return false;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text(
        'Cancel room reservation?',
        style: AppTextStyles.heading,
      ),
      content: Text('Cancel your booking for ${reservation.room.name}?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep Booking'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  try {
    await state.cancel(reservation);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Reservation cancelled.')));
    }
    return true;
  } on BookingException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
    return false;
  }
}

class BookingTile extends StatelessWidget {
  const BookingTile(this.booking, {super.key});
  final RoomReservation booking;

  @override
  Widget build(BuildContext context) {
    final saving = context.select<RoomProvider, bool>((p) => p.saving);
    return RoomReservationCard(
      reservation: booking,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoomReservationDetailsScreen(id: booking.id),
        ),
      ),
      onCancel: saving || !booking.endsAt.isAfter(DateTime.now())
          ? null
          : () => confirmRoomCancellation(context, booking),
    );
  }
}

class MyRoomReservationsScreen extends StatelessWidget {
  const MyRoomReservationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RoomProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Room Reservations', style: AppTextStyles.heading),
      ),
      body: SafeArea(
        top: false,
        child: state.isLoading || state.error != null
            ? const RoomStatus()
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  const RoomCacheNotice(),
                  if (state.reservations.isEmpty)
                    Text(
                      state.showingSavedData
                          ? 'No reservations saved on this device.'
                          : 'No room reservations yet.',
                      style: AppTextStyles.body,
                    ),
                  for (final booking in state.reservations) ...[
                    BookingTile(booking),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
      ),
    );
  }
}

class RoomReservationDetailsScreen extends StatelessWidget {
  const RoomReservationDetailsScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RoomProvider>();
    final reservation = state.byId(id);
    final appBar = AppBar(
      title: const Text('Reservation Details', style: AppTextStyles.heading),
    );
    if (state.isLoading || state.error != null || reservation == null) {
      return Scaffold(
        appBar: appBar,
        body: state.isLoading || state.error != null
            ? const RoomStatus()
            : const Center(child: Text('Reservation no longer available.')),
      );
    }
    final date = MaterialLocalizations.of(context)
        .formatFullDate(reservation.startsAt);
    final time = formatRoomTimeRange(
      context,
      reservation.startsAt,
      reservation.endsAt,
    );
    final now = DateTime.now();
    final isOver = !reservation.endsAt.isAfter(now);
    final minutes = reservation.endsAt.difference(now).inMinutes;
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            const RoomCacheNotice(),
            const Align(
              alignment: Alignment.centerLeft,
              child: NetworkCover(
                url: null,
                label: 'Room',
                width: 112,
                height: 152,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(reservation.room.name, style: AppTextStyles.title),
            Text(date, style: AppTextStyles.body),
            Text(time, style: AppTextStyles.body),
            const SizedBox(height: AppSpacing.sm),
            Text(
              isOver ? 'Completed' : 'Reserved to you',
              style: AppTextStyles.heading.copyWith(
                color: Theme.of(context).colorScheme.tertiary,
              ),
            ),
            if (!isOver && !reservation.startsAt.isAfter(now))
              Text(
                minutes == 0
                    ? 'Less than a minute remaining'
                    : '$minutes min remaining',
                style: AppTextStyles.body,
              ),
            const SizedBox(height: AppSpacing.lg),
            if (reservation.startsAt.isAfter(now)) ...[
              AppButton(
                label: 'Edit Reservation',
                onPressed: state.saving
                    ? null
                    : () => Navigator.of(context).push<RoomReservation>(
                        MaterialPageRoute(
                          builder: (_) => RoomBookingScreen(
                            room: reservation.room,
                            previous: reservation,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (!isOver)
              AppButton(
                label: 'Cancel Reservation',
                outlined: true,
                onPressed: state.saving
                    ? null
                    : () async {
                        final cancelled = await confirmRoomCancellation(
                          context,
                          reservation,
                        );
                        if (context.mounted && cancelled) {
                          Navigator.pop(context);
                        }
                      },
              ),
          ],
        ),
      ),
    );
  }
}
