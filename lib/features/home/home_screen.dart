import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/book_card.dart';
import '../../models/borrowing.dart';
import '../../models/room.dart';
import '../../models/room_reservation.dart';
import '../../providers/book_provider.dart';
import '../../providers/borrowing_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/settings_provider.dart';
import '../books/book_details_screen.dart';
import '../books/books_screen.dart';
import '../notifications/notifications_screen.dart';
import '../reservation/borrowing_actions.dart';
import '../rooms/room_booking_format.dart';
import '../rooms/room_details_screen.dart';
import '../rooms/room_reservations_screen.dart';
import '../rooms/room_status.dart';
import '../rooms/rooms_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _openBook(Borrowing borrowing) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BookDetailsScreen(
        book:
            context.read<BookProvider>().bookById(borrowing.bookId) ??
            borrowing.toBook(),
      ),
    ),
  );

  void _openBooks(String query) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          BooksScreen(initialQuery: query.trim(), showBackButton: true),
    ),
  );

  void _openNotifications() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const NotificationsScreen(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final borrowings = context.watch<BorrowingProvider>();
    final dueSoon = borrowings.borrowings;
    final colors = Theme.of(context).colorScheme;
    final roomBookings = context.watch<RoomProvider>();
    final now = roomBookings.now();
    final roomsReady = !roomBookings.isLoading && roomBookings.error == null;
    final upcoming = roomsReady
        ? roomBookings.upcomingReservations(now)
        : <RoomReservation>[];
    final rooms = roomBookings.rooms;
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final todayBookings = upcoming.where((b) => b.startsAt.isBefore(tomorrow));
    final laterBookings = upcoming.where((b) => !b.startsAt.isBefore(tomorrow));

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/images/libraryhub_logo.png',
                  width: AppSpacing.xl,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'LibraryHub',
                    style: AppTextStyles.title.copyWith(
                      color: colors.secondary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: _openNotifications,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Builder(
              builder: (context) {
                // Due-date reminders can be turned off in Profile.
                final due = context.watch<SettingsProvider>().dueReminders
                    ? dueSoon
                    : const <Borrowing>[];
                final book = due.firstOrNull;
                final booking =
                    todayBookings.firstOrNull ??
                    (book == null ? laterBookings.firstOrNull : null);
                if (booking == null && book == null) {
                  return const SizedBox.shrink();
                }
                final count = upcoming.length + due.length;
                final reminder = booking == null
                    ? '${book!.bookTitle} · Due ${book.dueLabel}'
                    : [
                        booking.room.name,
                        if (!DateUtils.isSameDay(booking.startsAt, now))
                          MaterialLocalizations.of(context)
                              .formatMediumDate(booking.startsAt),
                        formatRoomTimeRange(
                          context,
                          booking.startsAt,
                          booking.endsAt,
                        ),
                      ].join(' · ');
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      title: Text(
                        booking == null ? 'Book reminder' : 'Room reminder',
                        style: AppTextStyles.heading,
                      ),
                      subtitle: Text(
                        count > 1 ? '$reminder\n+${count - 1} more' : reminder,
                        style: AppTextStyles.body,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _openNotifications,
                    ),
                  ),
                );
              },
            ),
            AppTextField(
              label: 'Search',
              hint: 'Search books...',
              onSubmitted: _openBooks,
            ),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: colors.secondary,
                  ),
                  onPressed: () => _openBooks(''),
                  child: const Text('Browse Books', style: AppTextStyles.body),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: colors.secondary,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RoomsScreen(showBackButton: true),
                    ),
                  ),
                  child: const Text('Browse Rooms', style: AppTextStyles.body),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const RoomCacheNotice(),
            Text('Study rooms', style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.sm),
            if (!roomsReady)
              const RoomStatus()
            else if (rooms.isEmpty)
              const Text('No rooms found', style: AppTextStyles.body)
            else
              _RoomShortcuts(rooms),
            if (roomsReady) ...[
              if (upcoming.isEmpty && rooms.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'No room bookings today.',
                  style: AppTextStyles.body,
                ),
              ],
              for (final (heading, bookings) in [
                ("Today's room booking", todayBookings),
                ('Upcoming room bookings', laterBookings),
              ])
                if (bookings.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(heading, style: AppTextStyles.heading),
                  for (final booking in bookings) ...[
                    const SizedBox(height: AppSpacing.sm),
                    BookingTile(booking),
                  ],
                ],
            ],
            const SizedBox(height: AppSpacing.lg),
            Text('Due soon', style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.sm),
            if (borrowings.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (borrowings.error != null)
              TextButton(
                onPressed: borrowings.retry,
                child: Text('${borrowings.error!} Tap to retry.'),
              )
            else if (dueSoon.isEmpty)
              Text('Nothing due soon', style: AppTextStyles.body)
            else
              for (final borrowing in dueSoon) ...[
                BookCard(
                  book: borrowing.toBook(),
                  onTap: () => _openBook(borrowing),
                  onRemove: () => returnBorrowing(context, borrowing),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
          ],
        ),
      ),
    );
  }
}

class _RoomShortcuts extends StatelessWidget {
  const _RoomShortcuts(this.rooms);

  final List<Room> rooms;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        final columns = ((constraints.maxWidth + gap) / 144).floor().clamp(
          1,
          4,
        );
        final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          children: [
            for (final room in rooms)
              SizedBox(
                width: width,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.onSurface,
                    backgroundColor: colors.surface,
                    side: BorderSide(color: colors.outline),
                    padding: const EdgeInsets.symmetric(horizontal: gap),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.cardRadius,
                      ),
                    ),
                  ),
                  icon: Icon(
                    Icons.meeting_room_outlined,
                    color: colors.secondary,
                  ),
                  label: Text(room.name, style: AppTextStyles.body),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RoomDetailsScreen(room: room),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
