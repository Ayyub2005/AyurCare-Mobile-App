import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/utils/responsive.dart';
import 'package:ayurcare_app/views/widgets/neumorphic_container.dart';
import 'package:ayurcare_app/views/widgets/ayurvedic_background.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:ui'; 

class LoginView extends StatelessWidget {
  final AuthController _authController = Get.find<AuthController>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  LoginView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double maxWidth = screenWidth > 900 ? 600 : screenWidth * 0.95;

    return AyurvedicBackground(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: 30.h, horizontal: 20.w),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Top Section: Logo & Title
                  Column(
                    children: [
                      NeumorphicContainer(
                        width: 95.w, height: 95.w, borderRadius: 25.r,
                        backgroundColor: Colors.transparent,
                        borderColor: Colors.transparent,
                        padding: EdgeInsets.all(12.w),
                        child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.contain),
                      ),
                      SizedBox(height: 5.h),
                      Text(
                        "AyurCare",
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                            color: AppColors.forestGreen,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.bold
                        ),
                      ),
                      Text(
                        "Ancient Wisdom, Modern Wellness",
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: AppColors.textLight,
                            fontSize: 16.sp,
                            letterSpacing: 0.5
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),

                  // 2. Middle Section: Structured Auth Card
                  NeumorphicContainer(
                    borderRadius: 30.r,
                    gradient: LinearGradient(
                      colors: [AppColors.white, AppColors.creamSurface],
                      begin: Alignment.topCenter, end: Alignment.bottomCenter
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 30.h),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text("Welcome Back",
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: AppColors.forestGreen,
                                fontSize: 24.sp,
                                fontWeight: FontWeight.bold
                            )
                        ),
                        SizedBox(height: 15.h),

                        _buildInput("Username", Icons.person_outline, _usernameController),
                        SizedBox(height: 10.h),
                        _buildInput("Password", Icons.lock_outline, _passwordController, isPassword: true),
                        SizedBox(height: 10.h),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Get.toNamed('/forgot_password'),
                            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size(0,0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                            child: Text("Forgot Password?", style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.accentGold, fontWeight: FontWeight.bold, fontSize: 15.sp)),
                          ),
                        ),
                        SizedBox(height: 25.h),

                        // Login Button
                        Obx(() => GestureDetector(
                          onTap: _authController.isLoading.value
                              ? null
                              : () => _authController.login(_usernameController.text, _passwordController.text),
                          child: NeumorphicContainer(
                            padding: EdgeInsets.symmetric(vertical: 16.h),
                            borderRadius: 15.r,
                            gradient: LinearGradient(
                              colors: [AppColors.forestGreen, AppColors.primary, AppColors.mossGreen],
                              begin: Alignment.topLeft, end: Alignment.bottomRight
                            ),
                            showBorder: false,
                            isPressed: false,
                            child: Center(
                              child: _authController.isLoading.value
                                  ? SizedBox(width: 20.w, height: 20.w, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : Text(
                                  "LOGIN",
                                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      color: Colors.white,
                                      letterSpacing: 1.5,
                                      fontWeight: FontWeight.bold
                                  )
                              ),
                            ),
                          ),
                        )),
                      ],
                    ),
                  ),

                  SizedBox(height: 30.h),

                  // 3. Bottom Section: Signup Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("New to AyurCare? ", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textDark)),
                      GestureDetector(
                        onTap: () => Get.toNamed('/signup'),
                        child: Text(
                            "Create Account",
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput(String hint, IconData icon, TextEditingController ctrl, {bool isPassword = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, bottom: 5.h),
          child: Text(hint, style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 14.sp)),
        ),
        NeumorphicContainer(
          isPressed: true,
          borderRadius: 15.r,
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 0.h),
          backgroundColor: AppColors.parchment.withOpacity(0.5), 
          child: TextField(
            controller: ctrl,
            obscureText: isPassword,
            style: Theme.of(Get.context!).textTheme.bodyMedium,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 12.h),
              icon: Icon(icon, color: AppColors.primary, size: 20.sp),
              hintStyle: Theme.of(Get.context!).inputDecorationTheme.hintStyle,
            ),
          ),
        ),
      ],
    );
  }
}
