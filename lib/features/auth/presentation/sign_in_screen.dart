import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../application/auth_provider.dart';
import '../data/auth_repository.dart';
import 'widgets/sign_in_error_banner.dart';
import 'widgets/sign_in_perk_row.dart';

/// "Continue with Google". The router moves on once a session exists.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  static String messageFor(SignInError error) => switch (error) {
    SignInError.cancelled => 'Sign-in was cancelled. Try again when ready.',
    SignInError.offline =>
      'Can’t reach the internet. Connect to Wi-Fi or mobile data, then try '
          'again.',
    SignInError.notConfigured =>
      'Google sign-in isn’t set up for this version of the app yet.',
    SignInError.failed => 'Couldn’t sign in. Please try again.',
  };

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  bool _busy = false;
  SignInError? _error;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authUserProvider.notifier).signInWithGoogle();
    } on SignInException catch (e) {
      debugPrint('$e');
      if (mounted) setState(() => _error = e.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GradientBackground(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xxxl * 2,
                    AppSpacing.xl,
                    AppSpacing.xxl,
                  ),
                  child: Column(
                    children: [
                      const AppLogo(size: 88),
                      const SizedBox(height: AppSpacing.xxl),
                      Semantics(
                        header: true,
                        child: Text(
                          'Welcome to HapagPlan',
                          textAlign: TextAlign.center,
                          style: textTheme.displaySmall,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Sign in to keep your meal plan, grocery list and '
                        'favourites on every phone.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxxl),
                      const GlassCard(
                        child: Column(
                          spacing: AppSpacing.lg,
                          children: [
                            SignInPerkRow(
                              icon: Icons.calendar_month_outlined,
                              color: AppColors.tileBlue,
                              text: 'A week of Filipino meals, planned for you',
                            ),
                            SignInPerkRow(
                              icon: Icons.shopping_basket_outlined,
                              color: AppColors.tileMint,
                              text: 'One grocery list, with approx. ₱ costs',
                            ),
                            SignInPerkRow(
                              icon: Icons.no_food_outlined,
                              color: AppColors.dangerSoft,
                              text: 'Meals with your allergens are left out',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error case final error?) ...[
                      SignInErrorBanner(
                        message: SignInScreen.messageFor(error),
                        icon: switch (error) {
                          SignInError.cancelled => Icons.info_outline_rounded,
                          SignInError.offline => Icons.wifi_off_rounded,
                          _ => Icons.error_outline_rounded,
                        },
                        isWarning: error == SignInError.cancelled,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    PrimaryPillButton(
                      label: 'Continue with Google',
                      icon: Icons.account_circle_outlined,
                      isLoading: _busy,
                      onPressed: _signIn,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'We use your Google name and email only to set up your '
                      'account.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
