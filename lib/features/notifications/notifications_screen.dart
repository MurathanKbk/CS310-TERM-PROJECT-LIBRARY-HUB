import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/book_provider.dart';
import '../../models/borrowing.dart';
import '../../providers/borrowing_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/settings_provider.dart';
import '../books/book_details_screen.dart';
import '../rooms/room_booking_format.dart';
import '../rooms/room_reservations_screen.dart';
import '../rooms/room_status.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roomBookings = context.watch<RoomProvider>();
    final books = context.watch<BorrowingProvider>();
    // "Due date reminders" in Profile turns book due-date notifications off.
    final remindersOn = context.watch<SettingsProvider>().dueReminders;
    final dueBooks = remindersOn ? books.borrowings : const <Borrowing>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: AppTextStyles.heading),
      ),
      body: SafeArea(
        top: false,
        child: Builder(
          builder: (context) {
            final upcoming = roomBookings.upcomingReservations(
              roomBookings.now(),
            );
            final localizations = MaterialLocalizations.of(context);
            final colors = Theme.of(context).colorScheme;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                if (!remindersOn)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      context.tr(
                        'Due date reminders are off. You can turn them on in Profile.',
                      ),
                      style: AppTextStyles.caption,
                    ),
                  ),
                if (books.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (books.error != null)
                  TextButton(
                    onPressed: books.retry,
                    child: Text(books.error!),
                  ),
                const RoomCacheNotice(),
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
                        '${book.bookTitle} is due ${book.dueLabel}.',
                        style: AppTextStyles.body,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BookDetailsScreen(
                            book:
                                context.read<BookProvider>().bookById(
                                  book.bookId,
                                ) ??
                                book.toBook(),
                          ),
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
