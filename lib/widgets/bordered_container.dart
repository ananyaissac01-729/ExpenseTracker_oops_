import 'package:flutter/material.dart';
import 'package:oops/constants/app_colors.dart';

class BorderedContainer extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final double borderWidth;
  final double borderRadius;
  final bool hasShadow;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  const BorderedContainer({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderWidth = 3,
    this.borderRadius = 16,
    this.hasShadow = true,
    this.padding,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: margin,
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
           color: backgroundColor ?? (isDark ? AppColors.darkCard : AppColors.white),
        border: Border.all(
          color: AppColors.black, // Borders stay black for Neo-brutalism!
          width: borderWidth,
        ),
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: hasShadow
              ? const [
                  BoxShadow(
                    color: AppColors.black,
                    offset: Offset(4, 4),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: child,
      ),
    );
  }
}
