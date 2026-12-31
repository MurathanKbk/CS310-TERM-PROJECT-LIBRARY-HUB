import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_text_field.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/theme_provider.dart';
import '../auth/session.dart';
import '../notifications/notifications_screen.dart';
import '../reservation/my_borrowings_screen.dart';
import '../rooms/room_reservations_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'help_faq_screen.dart';
import 'profile_widgets.dart';

/// Shows the signed-in user's profile (Firestore users/{uid}) and settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _editProfile(BuildContext context, AppUser user) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EditProfileScreen(user: user)),
    );
  }

  void _openChangePassword(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen()),
    );
  }

  void _openHelp(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HelpFaqScreen()),
    );
  }

  Future<void> _chooseLanguage(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(context.tr('Language'), style: AppTextStyles.heading),
        children: [
          for (final language in SettingsProvider.languages)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(language),
              child: Row(
                children: [
                  Expanded(child: Text(language, style: AppTextStyles.body)),
                  if (language == settings.language)
                    Icon(
                      Icons.check,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked == null || picked == settings.language) return;
    // MaterialApp listens to SettingsProvider.locale, so the app switches
    // language right away.
    await settings.setLanguage(picked);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            context.tr('Language set to {language}.').replaceAll('{language}', picked),
          ),
        ),
      );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('Log out?'), style: AppTextStyles.heading),
        content: Text(
          context.tr('You will need to log in again to use LibraryHub.'),
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              context.tr('Log out'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<AuthProvider>().signOut();
    if (!context.mounted) return;
    await reloadUserData(context); // clears the previous user's data
    if (!context.mounted) return;
    goToLogin(context);
  }

  /// Asks for the password, then deletes the profile and the account.
  Future<void> _deleteAccount(BuildContext context) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (password == null || !context.mounted) return;

    final error = await context.read<AuthProvider>().deleteAccount(password);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(context.tr(error))));
      return;
    }
    await reloadUserData(context); // clears the deleted user's data
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(context.tr('Your account has been deleted.'))),
    );
    goToLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Profile'), style: AppTextStyles.heading),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            if (auth.isProfileFromCache && auth.profileSavedAt != null)
              OfflineNotice(savedAt: auth.profileSavedAt!),
            _ProfileSection(
              auth: auth,
              onEdit: (user) => _editProfile(context, user),
            ),
            SectionLabel(context.tr('Account')),
            SettingsCard(
              children: [
                SettingsTile(
                  icon: Icons.menu_book_outlined,
                  label: context.tr('My Borrowings'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const MyBorrowingsScreen()),
                  ),
                ),
                SettingsTile(
                  icon: Icons.meeting_room_outlined,
                  label: context.tr('My Room Reservations'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const MyRoomReservationsScreen()),
                  ),
                ),
                SettingsTile(
                  icon: Icons.lock_outline,
                  label: context.tr('Change Password'),
                  onTap: () => _openChangePassword(context),
                ),
              ],
            ),
            SectionLabel(context.tr('Preferences')),
            SettingsCard(
              children: [
                SettingsTile(
                  icon: Icons.notifications_none,
                  label: context.tr('Notifications'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
                  ),
                ),
                SettingsTile(
                  icon: Icons.alarm,
                  label: context.tr('Due date reminders'),
                  trailing: Switch(
                    value: settings.dueReminders,
                    activeTrackColor: colors.primary,
                    onChanged: (value) =>
                        context.read<SettingsProvider>().setDueReminders(value),
                  ),
                ),
                SettingsTile(
                  icon: Icons.dark_mode_outlined,
                  label: context.tr('Dark mode'),
                  trailing: Switch(
                    value: context.watch<ThemeProvider>().isDark,
                    activeTrackColor: colors.primary,
                    onChanged: (value) => context.read<ThemeProvider>().setDark(value),
                  ),
                ),
                SettingsTile(
                  icon: Icons.translate,
                  label: context.tr('Language'),
                  trailingText: settings.language,
                  onTap: () => _chooseLanguage(context),
                ),
              ],
            ),
            SectionLabel(context.tr('Support')),
            SettingsCard(
              children: [
                SettingsTile(
                  icon: Icons.help_outline,
                  label: context.tr('Help & FAQ'),
                  onTap: () => _openHelp(context),
                ),
                SettingsTile(
                  icon: Icons.info_outline,
                  label: context.tr('About LibraryHub'),
                  trailingText: 'v1.0',
                  trailing: SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _confirmLogout(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.minTapHeight),
                  foregroundColor: colors.error,
                  side: BorderSide(color: colors.error, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.fieldRadius),
                  ),
                ),
                child: Text(context.tr('Log out'), style: AppTextStyles.button),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton(
                onPressed: () => _deleteAccount(context),
                child: Text(
                  context.tr('Delete account'),
                  style: AppTextStyles.body.copyWith(color: colors.error),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

/// Profile card with its three states: loading, error (with Try Again)
/// and the loaded profile.
class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.auth, required this.onEdit});

  final AuthProvider auth;
  final ValueChanged<AppUser> onEdit;

  @override
  Widget build(BuildContext context) {
    final profile = auth.profile;

    if (auth.isLoading && profile == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (profile == null) {
      return Column(
        children: [
          Text(
            context.tr(auth.error ?? 'Could not load your profile.'),
            style: AppTextStyles.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => context.read<AuthProvider>().loadProfile(),
            child: Text(context.tr('Try Again')),
          ),
        ],
      );
    }

    return _ProfileHeader(user: profile, onEdit: () => onEdit(profile));
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.onEdit});

  final AppUser user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            InitialsAvatar(initials: user.initials),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.fullName.isEmpty ? context.tr('Add your name') : user.fullName,
                    style: AppTextStyles.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    user.email,
                    style: AppTextStyles.caption.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton(
              onPressed: onEdit,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.secondary,
                side: BorderSide(color: colors.secondary),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.fieldRadius),
                ),
              ),
              child: Text(context.tr('Edit'), style: AppTextStyles.caption),
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirmation dialog for deleting the account. Returns the entered
/// password, or null when the user cancels.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _passwordController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_passwordController.text.isEmpty) {
      setState(() => _error = 'Password is required');
      return;
    }
    Navigator.of(context).pop(_passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(context.tr('Delete account?'), style: AppTextStyles.heading),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(
                'Your profile and saved data will be permanently deleted. '
                'Enter your password to confirm.',
              ),
              style: AppTextStyles.body,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: context.tr('Password'),
              hint: '••••••••',
              controller: _passwordController,
              obscureText: true,
              errorText: context.trn(_error),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Cancel')),
        ),
        TextButton(
          onPressed: _confirm,
          child: Text(context.tr('Delete'), style: TextStyle(color: colors.error)),
        ),
      ],
    );
  }
}
