import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _displayNameController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;

    final username = _usernameController.text.trim().toLowerCase();
    final displayName = _displayNameController.text.trim();
    context.go(
      AppRoutes.home,
      extra: {'username': username, 'displayName': displayName},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBG,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Back to welcome',
                    onPressed: () => context.go(AppRoutes.welcome),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: const ButtonStyle(
                      backgroundColor: WidgetStatePropertyAll(AppColors.scrim),
                      foregroundColor: WidgetStatePropertyAll(Colors.white),
                      shape: WidgetStatePropertyAll(CircleBorder()),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                Text(
                  'Make it yours.',
                  style: AppTypography.headingLarge1.copyWith(fontSize: 36),
                ),
                const SizedBox(height: AppDimensions.sm),
                Text(
                  'Choose a username, then tell us what to call you.',
                  style: AppTypography.bodyMedium1.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                ),
                const SizedBox(height: AppDimensions.xl),
                CustomTextField(
                  label: 'Username',
                  hint: 'e.g. kipsyfan',
                  controller: _usernameController,
                  validator: Validators.validateUsername,
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  '3-20 characters: letters, numbers, or underscores.',
                  style: AppTypography.caption2.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
                CustomTextField(
                  label: 'Display name',
                  hint: 'What should we call you?',
                  controller: _displayNameController,
                  validator: (value) =>
                      Validators.validateRequired(value, 'Display name'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                const SizedBox(height: AppDimensions.xl),
                CustomButton(
                  text: 'Continue',
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: _continue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
