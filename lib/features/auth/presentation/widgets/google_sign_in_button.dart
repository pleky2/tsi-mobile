import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../bloc/auth_bloc.dart';

/// "Or" divider plus a full-width "Continue with Google" button.
///
/// One tap covers both login and first-time registration — the
/// `customerSocialLogin` extension finds-or-creates the customer, so the
/// same widget sits on the login AND sign-up pages.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Divider(
                color: isDark ? AppColors.neutral700 : AppColors.neutral200,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l10n.authOrDivider,
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w400,
                  fontSize: 14,
                  color: isDark ? AppColors.neutral400 : AppColors.neutral500,
                ),
              ),
            ),
            Expanded(
              child: Divider(
                color: isDark ? AppColors.neutral700 : AppColors.neutral200,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final isLoading = state is AuthLoading;
            return SizedBox(
              height: 50,
              child: Semantics(
                identifier: 'google_sign_in_button',
                button: true,
                child: OutlinedButton.icon(
                  key: const Key('google_sign_in_button'),
                  onPressed: isLoading
                      ? null
                      : () => context
                          .read<AuthBloc>()
                          .add(const AuthGoogleSignInRequested()),
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        isDark ? AppColors.neutral800 : AppColors.white,
                    side: BorderSide(
                      color:
                          isDark ? AppColors.neutral700 : AppColors.neutral200,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(54),
                    ),
                  ),
                  icon: SvgPicture.asset(
                    'assets/images/google_icon.svg',
                    width: 20,
                    height: 20,
                  ),
                  label: Text(
                    l10n.authContinueWithGoogle,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color:
                          isDark ? AppColors.neutral100 : AppColors.neutral900,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
