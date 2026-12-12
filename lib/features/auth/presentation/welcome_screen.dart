import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/custom_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _showProviderUnavailable(BuildContext context, String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$provider sign-in is not configured yet.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBG,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth * 0.06;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: constraints.maxHeight * 0.05,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Welcome to Kipsy',
                    style: AppTypography.headingLarge1.copyWith(
                      fontSize: (constraints.maxWidth * 0.1)
                          .clamp(28.0, 44.0)
                          .toDouble(),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    'Your personal space for the things you want to keep.',
                    style: AppTypography.bodyMedium1.copyWith(
                      color: AppColors.textSecondaryDark,
                      fontSize: (constraints.maxWidth * 0.045)
                          .clamp(14.0, 18.0)
                          .toDouble(),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Image.asset(
                        'assets/images/welcome_img.png',
                        width: constraints.maxWidth * 0.78,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  CustomButton(
                    text: 'Continue with email',
                    icon: const Icon(Icons.email_outlined, color: Colors.white),
                    onPressed: () => context.push(AppRoutes.login),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Row(
                    children: [
                      const Expanded(
                          child: Divider(color: AppColors.primaryTint)),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.md,
                        ),
                        child: Text(
                          'OR',
                          style: AppTypography.caption2.copyWith(
                            color: AppColors.textSecondaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Expanded(
                          child: Divider(color: AppColors.primaryTint)),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  CustomButton(
                    text: 'Continue with Google',
                    type: CustomButtonType.outline,
                    icon: Text(
                      'G',
                      style: AppTypography.titleLarge1.copyWith(
                        color: const Color(0xFF4285F4),
                      ),
                    ),
                    onPressed: () =>
                        _showProviderUnavailable(context, 'Google'),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  CustomButton(
                    text: 'Continue with Facebook',
                    type: CustomButtonType.outline,
                    icon: const Icon(
                      Icons.facebook,
                      color: Color(0xFF1877F2),
                    ),
                    onPressed: () =>
                        _showProviderUnavailable(context, 'Facebook'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
