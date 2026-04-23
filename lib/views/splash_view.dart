import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:ayurcare_app/views/widgets/ayurvedic_background.dart';
import 'package:http/http.dart' as http;
import 'package:ayurcare_app/services/api_constants.dart';

class SplashView extends StatefulWidget {
  @override
  _SplashViewState createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  final AuthController _authController = Get.find<AuthController>();
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    
    // Ping backend to wake up render server asynchronously
    http.get(Uri.parse(ApiConstants.baseUrl)).catchError((e) {
      print("Wake-up ping failed: $e");
      return http.Response('', 500); 
    });
    
    // Breathing Animation
    _animController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);
    
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    // Navigate after delay
    Future.delayed(Duration(seconds: 3), () {
      _authController.checkLoginStatus();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AyurvedicBackground(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated Logo
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 120.w,
                  height: 120.w,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.spa, // Lotus/Leaf icon
                    size: 70.sp,
                    color: AppColors.primary,
                  ),
                ),
              ),
              SizedBox(height: 30.h),
              
              // App Name
              Text(
                "AyurCare", 
                style: Theme.of(context).primaryTextTheme.displayLarge?.copyWith(
                  color: AppColors.textDark,
                  letterSpacing: 2.0
                )
              ),
              SizedBox(height: 10.h),
              
              // Tagline
              Text(
                "Holistic Health, Redefined.",
                style: Theme.of(context).primaryTextTheme.bodyLarge?.copyWith(
                   color: AppColors.textLight,
                   letterSpacing: 1.5,
                   fontSize: 14.sp
                ),
              ),
              
              SizedBox(height: 50.h),
              CircularProgressIndicator(color: AppColors.primary)
            ],
          ),
        ),
      ),
    );
  }
}
