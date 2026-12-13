import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/book_provider.dart';
import '../../providers/room_provider.dart';
import '../books/book_details_screen.dart';
import '../rooms/room_booking_format.dart';
import '../rooms/room_reservations_screen.dart';
import '../rooms/room_status.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.dismissed = const {}});

  final Set<String> dismissed;

  @override
  Widget build(BuildContext context) {
    final roomBookings = context.watch<RoomProvider>();
    final books = context.watch<BookProvider>();
    final dueBooks = books.books
        .where(
          (book) =>
              !book.isAvailable &&
              book.dueDate != null &&
              !dismissed.contains(book.id),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: AppTextStyles.heading),
      ),
      body: SafeArea(
        top: false,
        child: Builder(
          builder: (context) {
            final upcoming = roomBookings.upcomingReservations(DateTime.now());
            final localizations = MaterialLocalizations.of(context);
            final colors = Theme.of(context).colorScheme;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                if (books.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (books.error != null)
                  TextButton(
                    onPressed: books.loadBooks,
                    child: Text(books.error!),
                  ),
                if (roomBookings.isLoading || roomBookings.error != null)
                  const RoomStatus()
                else if (!books.isLoading &&
                    books.error == null &&
                    dueBooks.isEmpty &&
                    upcoming.isEmpty)
                  const Text(
                    'You have no notifications.',
                    style: AppTextStyles.body,
                  ),
                for (final book in dueBooks)
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.menu_book, color: colors.secondary),
                      title: const Text(
                        'Book due date',
                        style: AppTextStyles.heading,
                      ),
                      subtitle: Text(
                        '${book.title} is due ${book.dueDate}.',
                        style: AppTextStyles.body,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BookDetailsScreen(book: book),
                        ),
                      ),
                    ),
                  ),
                if (roomBookings.error == null)
                  for (final booking in upcoming)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.event_available,
                          color: colors.tertiary,
                        ),
                        title: const Text(
                          'Room booking',
                          style: AppTextStyles.heading,
                        ),
                        subtitle: Text(
                          '${booking.room.name}\n'
                          '${localizations.formatMediumDate(booking.startsAt)} · '
                          '${formatRoomTimeRange(context, booking.startsAt, booking.endsAt)}',
                          style: AppTextStyles.body,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                RoomReservationDetailsScreen(id: booking.id),
                          ),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
