import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/models/user_model.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/utils/responsive.dart';
import 'package:ayurcare_app/views/widgets/neumorphic_container.dart';
import 'package:ayurcare_app/views/widgets/ayurvedic_background.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({Key? key}) : super(key: key);

  @override
  _ForgotPasswordViewState createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final AuthController _authController = Get.find<AuthController>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _answerController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();

  int step = 1; // 1: Enter Username, 2: Answer Question, 3: Reset Password
  User? _user;
  int _questionIndex = 1;
  
  bool _isLoading = false;

  void _verifyUsername() async {
    String username = _usernameController.text.trim();
    if (username.isEmpty) {
      Get.snackbar("Error", "Enter username");
      return;
    }
    
    setState(() => _isLoading = true);
    var user = await _authController.getUserForReset(username);
    setState(() => _isLoading = false);
    
    if (user != null) {
      List<int> available = [];
      if (user.securityQuestion1.isNotEmpty) available.add(1);
      if (user.securityQuestion2.isNotEmpty) available.add(2);
      if (user.securityQuestion3.isNotEmpty) available.add(3);
      if (available.isEmpty) available.add(1); 

      setState(() {
        _user = user;
        _questionIndex = available[Random().nextInt(available.length)];
        step = 2;
      });
    } else {
      Get.snackbar("Error", "User not found");
    }
  }

  void _verifyAnswer() {
    String correctAnswer = "";
    if (_questionIndex == 1) correctAnswer = _user?.securityAnswer1 ?? "";
    else if (_questionIndex == 2) correctAnswer = _user?.securityAnswer2 ?? "";
    else if (_questionIndex == 3) correctAnswer = _user?.securityAnswer3 ?? "";

    if (_answerController.text.trim().toLowerCase() == correctAnswer.toLowerCase()) {
      setState(() {
        step = 3;
      });
    } else {
      Get.snackbar("Error", "Incorrect Answer");
    }
  }

  void _resetPassword() async {
    if (_newPasswordController.text.isEmpty) return;
    
    setState(() => _isLoading = true);
    bool success = await _authController.resetPassword(_user!.username, _newPasswordController.text.trim());
    setState(() => _isLoading = false);
    
    if (success) {
      Get.snackbar("Success", "Password reset successfully");
      Get.offAllNamed('/login');
    }
  }

  String _getCurrentQuestion() {
    if (_user == null) return "";
    if (_questionIndex == 1) return _user!.securityQuestion1;
    if (_questionIndex == 2) return _user!.securityQuestion2;
    if (_questionIndex == 3) return _user!.securityQuestion3;
    return "";
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double maxWidth = screenWidth > 900 ? 500 : screenWidth * 0.9;
    
    return AyurvedicBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: 40.h),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
               // Header
               Padding(
                 padding: EdgeInsets.symmetric(horizontal: 20.w),
                 child: Row(
                   children: [
                      GestureDetector(
                        onTap: () {
                          if (step > 1) {
                            setState(() => step--);
                          } else {
                            Get.back();
                          }
                        },
                        child: NeumorphicContainer(
                          padding: EdgeInsets.all(10.w),
                          borderRadius: 30.r,
                          child: Icon(Icons.arrow_back_ios_new, size: 20.sp, color: AppColors.primary),
                        ),
                      ),
                      Expanded(
                        child: Text("Recovery", 
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.displayMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)
                        ),
                      ),
                      SizedBox(width: 40.w), 
                   ],
                 ),
               ),
               
               SizedBox(height: 30.h),

                // Structured Recovery Card
                NeumorphicContainer(
                  width: maxWidth,
                  margin: EdgeInsets.symmetric(horizontal: 20.w),
                  borderRadius: 30.r,
                  backgroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 25.w, vertical: 40.h),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                         if (step == 1) ...[
                            Text("Find Your Account", 
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textDark)
                            ),
                            SizedBox(height: 10.h),
                            Text("Enter your username to begin recovery.", 
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textLight)
                            ),
                            SizedBox(height: 30.h),
                            _buildInput("Username", Icons.person_outline, _usernameController),
                            SizedBox(height: 30.h),
                            _buildButton("Find Account", _verifyUsername),
                         ] else if (step == 2) ...[
                            Text("Security Check", 
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textDark)
                            ),
                            SizedBox(height: 10.h),
                            Text("Answer the following security question:", 
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textLight)
                            ),
                            SizedBox(height: 20.h),
                            NeumorphicContainer(
                              padding: EdgeInsets.all(15.w),
                              backgroundColor: AppColors.base.withOpacity(0.3),
                              borderRadius: 15.r,
                              child: Text(_getCurrentQuestion(), 
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: AppColors.primary, fontWeight: FontWeight.bold)
                              ),
                            ),
                            SizedBox(height: 25.h),
                            _buildInput("Your Answer", Icons.vpn_key_outlined, _answerController),
                            SizedBox(height: 30.h),
                            _buildButton("Verify Identity", _verifyAnswer),
                         ] else if (step == 3) ...[
                            Text("Reset Password", 
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textDark)
                            ),
                            SizedBox(height: 25.h),
                            _buildInput("Enter New Password", Icons.lock_outline, _newPasswordController, isPassword: true),
                            SizedBox(height: 30.h),
                            _buildButton("Reset Password", _resetPassword),
                         ],
                      ],
                  ),
                ),
              ],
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
           child: Text(hint, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp, color: AppColors.textDark)),
         ),
         NeumorphicContainer(
          borderRadius: 15.r,
          isPressed: true,
          backgroundColor: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          child: TextField(
            controller: ctrl,
            obscureText: isPassword,
            style: Theme.of(context).textTheme.bodyMedium,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              prefixIcon: Icon(icon, color: AppColors.primary, size: 20.sp),
              prefixIconConstraints: BoxConstraints(minWidth: 40, minHeight: 0),
              hintStyle: Theme.of(context).inputDecorationTheme.hintStyle
            ),
          ),
        ),
       ],
     );
  }

  Widget _buildButton(String text, VoidCallback onPressed) {
    return GestureDetector(
      onTap: _isLoading ? null : onPressed,
      child: NeumorphicContainer(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        backgroundColor: AppColors.primary,
        borderRadius: 15.r,
        child: Center(
          child: _isLoading 
            ? SizedBox(width: 24.w, height: 24.w, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              letterSpacing: 1.2
            )),
        ),
      ),
    );
  }
}
