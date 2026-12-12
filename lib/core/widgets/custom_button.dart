import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_typography.dart';

enum CustomButtonType { primary, secondary, outline, text }

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final CustomButtonType type;
  final bool isLoading;
  final Widget? icon;
  final double? width;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.type = CustomButtonType.primary,
    this.isLoading = false,
    this.icon,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final childContent = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: type == CustomButtonType.primary ? Colors.white : AppColors.primary,
            ),
          )
        else ...[
          if (icon != null) ...[icon!, const SizedBox(width: 8)],
          Text(
            text,
            style: AppTypography.titleLarge2.copyWith(
              fontSize: 16,
              color: _getTextColor(isDark),
            ),
          ),
        ],
      ],
    );

    return SizedBox(
      width: width ?? double.infinity,
      height: AppDimensions.buttonHeight,
      child: Material(
        color: _getBackgroundColor(isDark),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          child: Container(
            alignment: Alignment.center,
            decoration: _getBoxDecoration(isDark),
            child: childContent,
          ),
        ),
      ),
    );
  }

  Color _getBackgroundColor(bool isDark) {
    if (onPressed == null) return isDark ? AppColors.primary : Colors.grey.shade300;
    switch (type) {
      case CustomButtonType.primary:
        return AppColors.primary;
      case CustomButtonType.secondary:
        return isDark ? AppColors.primary : Colors.grey.shade200;
      case CustomButtonType.outline:
      case CustomButtonType.text:
        return Colors.transparent;
    }
  }

  Color _getTextColor(bool isDark) {
    if (onPressed == null) return Colors.grey;
    switch (type) {
      case CustomButtonType.primary:
        return Colors.white;
      case CustomButtonType.secondary:
        return isDark ? AppColors.primary : AppColors.textPrimaryLight;
      case CustomButtonType.outline:
      case CustomButtonType.text:
        return AppColors.primary;
    }
  }

  BoxDecoration? _getBoxDecoration(bool isDark) {
    if (type == CustomButtonType.outline) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(
          color: onPressed == null ? Colors.grey : AppColors.primary,
          width: 1.5,
        ),
      );
    }
    return null;
  }
}