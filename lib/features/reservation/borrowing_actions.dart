import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_text_styles.dart';
import '../../models/book.dart';
import '../../models/borrowing.dart';
import '../../providers/book_provider.dart';
import '../../providers/borrowing_provider.dart';

const extendDays = 7;

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title, style: AppTextStyles.heading),
      content: Text(message, style: AppTextStyles.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed == true;
}

Future<void> returnBorrowing(BuildContext context, Borrowing borrowing) async {
  final ok = await _confirm(
    context,
    title: 'Return book',
    message: 'Mark "${borrowing.bookTitle}" as returned?',
    action: 'Return',
  );
  if (!ok || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final books = context.read<BookProvider>();
  final error = await context.read<BorrowingProvider>().returnBook(borrowing);
  if (error == null) {
    await books.setStatus(borrowing.bookId, BookStatus.available);
  }
  messenger.showSnackBar(
    SnackBar(content: Text(error ?? '"${borrowing.bookTitle}" returned.')),
  );
}

Future<void> extendBorrowing(BuildContext context, Borrowing borrowing) async {
  final newDue = Borrowing.formatShortDate(
    borrowing.dueDate.add(const Duration(days: extendDays)),
  );
  final ok = await _confirm(
    context,
    title: 'Extend due date',
    message:
        'Extend "${borrowing.bookTitle}" by $extendDays days? '
        'The new due date will be $newDue.',
    action: 'Extend',
  );
  if (!ok || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final books = context.read<BookProvider>();
  final error = await context.read<BorrowingProvider>().extend(
    borrowing,
    extendDays,
  );
  if (error == null) {
    await books.setStatus(
      borrowing.bookId,
      BookStatus.borrowed,
      dueDate: newDue,
    );
  }
  messenger.showSnackBar(
    SnackBar(content: Text(error ?? 'Due date moved to $newDue.')),
  );
}
