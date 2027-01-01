import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class StaleDataBanner extends StatelessWidget {
  const StaleDataBanner({super.key, required this.savedAt});

  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final time = savedAt;
    final when = time == null
        ? null
        : '${localizations.formatShortDate(time)} '
              '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(time))}';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.fieldRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 20, color: colors.onSecondaryContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              when == null
                  ? context.tr(
                      'Saved room data may be out of date. Reconnect to change bookings.',
                    )
                  : context
                        .tr('Offline. Data may be out of date (saved {time}).')
                        .replaceAll('{time}', when),
              style: AppTextStyles.caption.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
