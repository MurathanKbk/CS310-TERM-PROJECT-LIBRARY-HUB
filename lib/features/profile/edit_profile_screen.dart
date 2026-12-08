import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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

    final error = await context.read<AuthProvider>().updateProfile(updated);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Profile updated.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Profile', style: AppTextStyles.heading),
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
              label: 'Full name',
              hint: 'Your full name',
              controller: _nameController,
              errorText: _nameError,
            ),
            const SizedBox(height: AppSpacing.md),
            // Email is the login id in Firebase Auth, so it is not edited here.
            AppTextField(
              label: 'Email',
              hint: 'name@sabanciuniv.edu',
              controller: _emailController,
              readOnly: true,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Email is your login and cannot be changed.',
              style: AppTextStyles.caption.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Student ID',
              hint: '00012345',
              controller: _studentIdController,
              keyboardType: TextInputType.number,
              errorText: _studentIdError,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Phone number',
              hint: '+90 5xx xxx xx xx',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: isLoading ? 'Saving...' : 'Save changes',
              onPressed: isLoading ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
