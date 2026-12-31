import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_logo.dart';
import '../../providers/auth_provider.dart';
import 'login_screen.dart';
import 'session.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decideStart();
  }

  /// Shows the splash for at least 1.5 seconds while Firebase restores the
  /// saved session, then opens Home if the user is still signed in,
  /// otherwise Login.
  Future<void> _decideStart() async {
    final auth = context.read<AuthProvider>();
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 1500)),
      auth.ready.timeout(const Duration(seconds: 10), onTimeout: () {}),
    ]);
    if (!mounted) return;
    if (auth.isLoggedIn) {
      goToApp(context);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            children: [
              const Spacer(),
              const AppLogo(size: 96),
              const SizedBox(height: AppSpacing.md),
              Text(
                'LibraryHub',
                style: AppTextStyles.title.copyWith(
                  color: colors.secondary,
                  fontSize: 32,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.tr('Your campus library, in your pocket'),
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 120,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    color: colors.primary,
                    backgroundColor: colors.outline,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
