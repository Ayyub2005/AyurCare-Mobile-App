import 'package:flutter/material.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'dart:math' as math;

class AyurvedicBackground extends StatelessWidget {
  final Widget child;
  final bool showMandala;

  const AyurvedicBackground({
    Key? key,
    required this.child,
    this.showMandala = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.base,
      body: Stack(
        children: [
          // 1. Deep Rich Base Gradient
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.warmGoldParchment,   // Darkest at bottom
                  AppColors.base,                 // Mid
                  AppColors.creamSurface,         // Slightly lighter top
                ],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
            ),
          ),

          // 2. Emerald Radial Glow (Top Left Corner)
          Positioned(
             top: -80, left: -80,
             child: Container(
               width: 320, height: 320,
               decoration: BoxDecoration(
                 shape: BoxShape.circle,
                 gradient: RadialGradient(
                   colors: [
                     AppColors.primary.withOpacity(0.10),
                     AppColors.primary.withOpacity(0.03),
                     Colors.transparent,
                   ],
                   stops: const [0.0, 0.5, 1.0],
                 ),
               ),
             ),
          ),

          // 3. Gold Glow (Bottom Right)
          Positioned(
             bottom: -60, right: -60,
             child: Container(
               width: 260, height: 260,
               decoration: BoxDecoration(
                 shape: BoxShape.circle,
                 gradient: RadialGradient(
                   colors: [
                     AppColors.accentGold.withOpacity(0.10),
                     AppColors.accentGold.withOpacity(0.03),
                     Colors.transparent,
                   ],
                   stops: const [0.0, 0.5, 1.0],
                 ),
               ),
             ),
          ),

          // 4. Subtle Mandala (Ink style)
          if (showMandala)
            Positioned.fill(
              child: CustomPaint(
                painter: _AyurvedicPainter(),
              ),
            ),
          
          // 5. Content
          child,
        ],
      ),
    );
  }
}

class _AyurvedicPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Gold hairline rings — top right
    final ringPaint = Paint()
      ..color = AppColors.accentGold.withOpacity(0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final center = Offset(size.width * 0.88, size.height * 0.12);
    for (int i = 0; i < 4; i++) {
      canvas.drawCircle(center, 45.0 + i * 28.0, ringPaint);
    }

    // Emerald leaf vein lines — bottom left corner
    final leafPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    final bottomLeft = Offset(size.width * 0.08, size.height * 0.88);
    for (int i = 0; i < 5; i++) {
      canvas.drawCircle(bottomLeft, 35.0 + i * 22.0, leafPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
