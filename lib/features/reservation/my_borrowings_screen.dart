import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/book_card.dart';
import '../../models/borrowing.dart';
import '../../providers/book_provider.dart';
import '../../providers/borrowing_provider.dart';
import '../books/book_details_screen.dart';
import 'borrowing_actions.dart';

class MyBorrowingsScreen extends StatelessWidget {
  const MyBorrowingsScreen({super.key});

  Future<void> _showActions(BuildContext context, Borrowing borrowing) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(borrowing.bookTitle, style: AppTextStyles.heading),
              subtitle: Text(
                'Due ${borrowing.dueLabel}',
                style: AppTextStyles.body,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('View book details'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                final book =
                    context.read<BookProvider>().bookById(borrowing.bookId) ??
                    borrowing.toBook();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BookDetailsScreen(book: book),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.update),
              title: const Text('Extend by $extendDays days'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                extendBorrowing(context, borrowing);
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment_return_outlined),
              title: const Text('Return book'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                returnBorrowing(context, borrowing);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BorrowingProvider>();
    final colors = Theme.of(context).colorScheme;

    Widget body;
    if (provider.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null) {
      body = _Message(
        icon: Icons.error_outline,
        title: provider.error!,
        action: TextButton(
          onPressed: provider.retry,
          child: const Text('Try again'),
        ),
      );
    } else if (provider.borrowings.isEmpty) {
      body = const _Message(
        icon: Icons.menu_book_outlined,
        title: 'No borrowed books',
        subtitle: 'Books you reserve will appear here.',
      );
    } else {
      final items = provider.borrowings;
      body = ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final borrowing = items[index];
          return BookCard(
            book: borrowing.toBook(),
            onTap: () => _showActions(context, borrowing),
            onRemove: () => returnBorrowing(context, borrowing),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('My Borrowings', style: AppTextStyles.heading),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        scrolledUnderElevation: 0,
      ),
      body: body,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppSpacing.xl * 2, color: colors.onSurfaceVariant),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: AppTextStyles.heading,
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle!,
                style: AppTextStyles.body.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.sm),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
