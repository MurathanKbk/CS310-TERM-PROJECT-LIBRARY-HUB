import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../auth/auth_validators.dart';
import 'profile_widgets.dart';

/// Edit profile form. Saves the changes to Firestore (users/{uid})
/// through AuthProvider.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _nameController = TextEditingController(text: widget.user.fullName);
  late final _emailController = TextEditingController(text: widget.user.email);
  late final _studentIdController =
      TextEditingController(text: widget.user.studentId);
  late final _phoneController = TextEditingController(text: widget.user.phone);

  String? _nameError;
  String? _studentIdError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _studentIdController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _nameError =
          AuthValidators.requiredField(_nameController.text, 'Full name');
      _studentIdError =
          AuthValidators.requiredField(_studentIdController.text, 'Student ID');
    });
    if (_nameError != null || _studentIdError != null) return;

    final updated = widget.user.copyWith(
      fullName: _nameController.text.trim(),
      studentId: _studentIdController.text.trim(),
      phone: _phoneController.text.trim(),
    );

    final auth = context.read<AuthProvider>();
    final error = await auth.updateProfile(updated);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(context.tr(error))));
      return;
    }
    // Offline the save does not reach the server yet: it is kept on the
    // device and Firestore sends it when the connection comes back.
    final message = auth.lastSaveQueued
        ? "Saved on this device. It will sync when you're back online."
        : 'Profile updated.';
    messenger.showSnackBar(SnackBar(content: Text(context.tr(message))));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Edit Profile'), style: AppTextStyles.heading),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Center(
              child: InitialsAvatar(initials: widget.user.initials, size: 96),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: context.tr('Full name'),
              hint: context.tr('Your full name'),
              controller: _nameController,
              errorText: context.trn(_nameError),
            ),
            const SizedBox(height: AppSpacing.md),
            // Email is the login id in Firebase Auth, so it is not edited here.
            AppTextField(
              label: context.tr('Email'),
              hint: 'name@sabanciuniv.edu',
              controller: _emailController,
              readOnly: true,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr('Email is your login and cannot be changed.'),
              style: AppTextStyles.caption.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: context.tr('Student ID'),
              hint: '00012345',
              controller: _studentIdController,
              keyboardType: TextInputType.number,
              errorText: context.trn(_studentIdError),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: context.tr('Phone number'),
              hint: '+90 5xx xxx xx xx',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: context.tr(isLoading ? 'Saving...' : 'Save changes'),
              onPressed: isLoading ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
