import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/book_card.dart';
import '../../models/book.dart';
import '../../models/room_reservation.dart';
import '../../providers/book_provider.dart';
import '../../providers/room_provider.dart';
import '../books/book_details_screen.dart';
import '../books/books_screen.dart';
import '../notifications/notifications_screen.dart';
import '../rooms/room_booking_format.dart';
import '../rooms/room_reservations_screen.dart';
import '../rooms/room_status.dart';
import '../rooms/rooms_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Kopya liste: X'e basinca sadece ekrandaki liste degisir.
  final Set<String> _dismissed = {};
  List<Book> get _dueSoon => context
      .read<BookProvider>()
      .books
      .where((b) => !b.isAvailable && !_dismissed.contains(b.id))
      .toList();

  void _remove(Book book) => setState(() => _dismissed.add(book.id));

  void _openBooks(String query) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          BooksScreen(initialQuery: query.trim(), showBackButton: true),
    ),
  );

  void _openNotifications() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NotificationsScreen(dismissed: _dismissed),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final colors = Theme.of(context).colorScheme;
    final roomBookings = context.watch<RoomProvider>();
    final now = DateTime.now();
    final upcoming = roomBookings.error == null
        ? roomBookings.upcomingReservations(now)
        : <RoomReservation>[];
    final todayBookings = upcoming
        .where((b) => DateUtils.isSameDay(b.startsAt, now))
        .toList();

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
                final due = _dueSoon.where((book) => book.dueDate != null);
                final booking = todayBookings.firstOrNull;
                final book = due.firstOrNull;
                if (booking == null && book == null) {
                  return const SizedBox.shrink();
                }
                final count = upcoming.length + due.length;
                final reminder = booking == null
                    ? '${book!.title} · Due ${book.dueDate}'
                    : '${booking.room.name} · ${formatRoomTimeRange(context, booking.startsAt, booking.endsAt)}';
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
            const SizedBox(height: AppSpacing.lg),
            Text('Due soon', style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.sm),
            if (provider.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (provider.error != null)
              Text(provider.error!, style: AppTextStyles.body)
            else if (_dueSoon.isEmpty)
              Text('Nothing due soon', style: AppTextStyles.body),
            for (final book in _dueSoon) ...[
              BookCard(
                book: book,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookDetailsScreen(book: book),
                  ),
                ),
                onRemove: () => _remove(book),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
            Text("Today's room booking", style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.sm),
            if (roomBookings.isLoading || roomBookings.error != null)
              const RoomStatus()
            else if (todayBookings.isEmpty)
              const Text('No room bookings today.', style: AppTextStyles.body)
            else
              for (final booking in todayBookings) ...[
                BookingTile(booking),
                const SizedBox(height: AppSpacing.sm),
              ],
          ],
        ),
      ),
    );
  }
}
