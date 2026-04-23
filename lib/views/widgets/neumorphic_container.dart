import 'package:flutter/material.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class NeumorphicContainer extends StatelessWidget {
  final Widget? child;
  final double? width;
  final double? height;
  final EdgeInsets? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Gradient? gradient; 
  final double borderRadius;
  final bool isPressed; 
  final bool showBorder;
  final Color? borderColor;

  const NeumorphicContainer({
    Key? key,
    this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.backgroundColor, 
    this.gradient,
    this.borderRadius = 15.0,
    this.isPressed = false,
    this.showBorder = true,
    this.borderColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color effectiveBg = backgroundColor ?? AppColors.creamSurface;
    if (isPressed) {
      effectiveBg = Color.alphaBlend(Colors.black.withOpacity(0.05), effectiveBg);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: width,
      height: height,
      margin: margin,
      padding: padding ?? EdgeInsets.zero,
      decoration: BoxDecoration(
        color: gradient == null ? effectiveBg : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius.r),
        border: showBorder ? Border.all(
          color: borderColor ?? AppColors.goldenBrown,
          width: 1.5.w,
        ) : null,
      ),
      child: child,
    );
  }
}
