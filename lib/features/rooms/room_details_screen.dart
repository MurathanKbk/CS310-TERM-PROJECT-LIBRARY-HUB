import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/network_cover.dart';
import '../../models/room.dart';
import '../../models/room_reservation.dart';
import '../../providers/room_provider.dart';
import 'room_booking_screen.dart';
import 'room_reservations_screen.dart';
import 'room_status.dart';

class RoomDetailsScreen extends StatelessWidget {
  const RoomDetailsScreen({super.key, required this.room});

  final Room room;

  Future<void> _reserve(BuildContext context) async {
    final reservation = await Navigator.of(context).push<RoomReservation>(
      MaterialPageRoute(builder: (_) => RoomBookingScreen(room: room)),
    );
    if (!context.mounted || reservation == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RoomReservationDetailsScreen(id: reservation.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RoomProvider>();
    final current = state.roomById(room.id);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Room Details', style: AppTextStyles.heading),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: state.isLoading || state.error != null
            ? const RoomStatus()
            : current == null
            ? const Center(child: Text('This room is no longer available.'))
            : ListView(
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
                  Text(current.name, style: AppTextStyles.title),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    current.scheduledToday(DateTime.now())
                        ? 'Scheduled today'
                        : 'Available',
                    style: AppTextStyles.heading.copyWith(
                      color: colors.tertiary,
                    ),
                  ),
                  const Text(
                    'You can reserve this room for up to two hours.',
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Reserve',
                    onPressed: () => _reserve(context),
                  ),
                ],
              ),
      ),
    );
  }
}
