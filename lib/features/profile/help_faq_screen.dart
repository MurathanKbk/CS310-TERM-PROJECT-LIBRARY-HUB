import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import 'profile_widgets.dart';

/// Frequently asked questions about using LibraryHub.
class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  // Question / answer pairs. Both are translated with context.tr.
  static const _faqs = [
    (
      'How long can I borrow a book?',
      'When you reserve a book you choose the duration, from 1 to 30 days. '
          'You can see the due date in My Borrowings.',
    ),
    (
      'Can I extend a borrowing?',
      'Yes. Open My Borrowings and tap Extend to add 7 more days to the due date.',
    ),
    (
      'How do I book a study room?',
      'Go to the Rooms tab, choose a room and pick a free time slot.',
    ),
    (
      'How do I cancel a room reservation?',
      'Open My Room Reservations from your Profile and cancel the booking there.',
    ),
    (
      'How do due date reminders work?',
      'When Due date reminders is on, books that are due appear on Home and '
          'in Notifications. You can turn it off in Profile.',
    ),
    (
      'Can I use the app without internet?',
      'Yes. Your profile and recently loaded data stay visible offline. '
          'Changes you make are saved on the device and sync when you are back online.',
    ),
    (
      'I forgot my password. What should I do?',
      'Tap Forgot password? on the Login screen and we will email you a reset link.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Help & FAQ'), style: AppTextStyles.heading),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            SettingsCard(
              children: [
                for (final (question, answer) in _faqs)
                  ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: Text(context.tr(question), style: AppTextStyles.body),
                    childrenPadding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    expandedAlignment: Alignment.centerLeft,
                    children: [
                      Text(
                        context.tr(answer),
                        style: AppTextStyles.body.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              context.tr('Still need help? Ask at the library front desk.'),
              style: AppTextStyles.caption.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
