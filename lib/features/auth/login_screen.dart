import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../providers/auth_provider.dart';
import 'auth_validators.dart';
import 'forgot_password_screen.dart';
import 'session.dart';
import 'sign_up_screen.dart';

/// Login screen. Signs in with Firebase Authentication (email + password).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _emailError = AuthValidators.email(_emailController.text);
      _passwordError =
          AuthValidators.requiredField(_passwordController.text, 'Password');
    });
    if (_emailError != null || _passwordError != null) return;

    final error = await context.read<AuthProvider>().signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.tr(error))));
      return;
    }
    // Signed in: open the app and remove Login from the back stack.
    goToApp(context);
  }

  void _openForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ForgotPasswordScreen(initialEmail: _emailController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            const SizedBox(height: AppSpacing.xl),
            const Align(
              alignment: Alignment.centerLeft,
              child: AppLogo(size: 48),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(context.tr('Welcome back'), style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.tr('Log in to continue to LibraryHub'),
              style: AppTextStyles.body.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              label: context.tr('Email'),
              hint: 'name@sabanciuniv.edu',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              errorText: context.trn(_emailError),
              onChanged: (_) {
                if (_emailError != null) setState(() => _emailError = null);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: context.tr('Password'),
              hint: '••••••••',
              controller: _passwordController,
              obscureText: true,
              errorText: context.trn(_passwordError),
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _openForgotPassword,
                child: Text(
                  context.tr('Forgot password?'),
                  style: AppTextStyles.body.copyWith(color: colors.secondary),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: context.tr(isLoading ? 'Logging in...' : 'Log in'),
              onPressed: isLoading ? null : _login,
            ),
            const SizedBox(height: AppSpacing.lg),
            _BottomLink(
              text: context.tr("Don't have an account?"),
              linkText: context.tr('Sign up'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SignUpScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Question? Link" row used at the bottom of the auth screens.
class _BottomLink extends StatelessWidget {
  const _BottomLink({
    required this.text,
    required this.linkText,
    required this.onTap,
  });

  final String text;
  final String linkText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          text,
          style: AppTextStyles.body.copyWith(color: colors.onSurfaceVariant),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            linkText,
            style: AppTextStyles.body.copyWith(
              color: colors.secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
