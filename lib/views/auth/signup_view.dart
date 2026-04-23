import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/utils/responsive.dart';
import 'package:ayurcare_app/views/widgets/neumorphic_container.dart';
import 'package:ayurcare_app/views/widgets/ayurvedic_background.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:ui'; 

class SignupView extends StatelessWidget {
  final AuthController _authController = Get.find<AuthController>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  
  // Security Questions
  final TextEditingController _q1Controller = TextEditingController();
  final TextEditingController _a1Controller = TextEditingController();
  final TextEditingController _q2Controller = TextEditingController();
  final TextEditingController _a2Controller = TextEditingController();
  final TextEditingController _q3Controller = TextEditingController();
  final TextEditingController _a3Controller = TextEditingController();

  SignupView({Key? key}) : super(key: key);

  // State for stepper
  final RxInt step = 1.obs;
  final RxString selectedGender = ''.obs;

  // List of Security Questions
  final List<String> _securityQuestionsList = [
    "What was the name of your first pet?",
    "In what city were you born?",
    "What is your mother's maiden name?",
    "What was the name of your first school?",
    "What is your favorite food?",
    "What is your dream destination?",
    "Who was your childhood hero?"
  ];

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
                  // Header
                  Row(
                    children: [
                       GestureDetector(
                         onTap: () {
                           if (step.value > 1) {
                             step.value--;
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
                         child: Obx(() => Text(
                           step.value == 1 ? "Create Account" : "Security Setup", 
                           textAlign: TextAlign.center,
                           style: Theme.of(context).textTheme.displayMedium?.copyWith(
                             color: AppColors.primary, 
                             fontWeight: FontWeight.bold,
                             fontSize: 24.sp
                           )
                         )),
                       ),
                       SizedBox(width: 40.w), 
                    ],
                  ),
                  SizedBox(height: 30.h),
                  
                  // Structured Auth Card Content
                  NeumorphicContainer(
                    borderRadius: 30.r,
                    gradient: LinearGradient(
                      colors: [AppColors.white, AppColors.creamSurface],
                      begin: Alignment.topLeft, end: Alignment.bottomRight
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 25.w, vertical: 30.h),
                    child: Obx(() => Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (step.value == 1) ...[
                            Text("Step 1 of 2", textAlign: TextAlign.center, style: TextStyle(color: AppColors.mossGreen, fontWeight: FontWeight.bold)),
                            SizedBox(height: 5.h),
                            Text("Let's get started", textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textDark)),
                            SizedBox(height: 25.h),
                            
                            _buildInput("Username", Icons.person_outline, _usernameController),
                            SizedBox(height: 15.h),
                            _buildInput("Password", Icons.lock_outline, _passwordController, isPassword: true),
                            SizedBox(height: 15.h),
                            _buildInput("Confirm Password", Icons.lock_outline, _confirmPasswordController, isPassword: true),
                            SizedBox(height: 15.h),
                            
                            // Gender selection
                            Padding(
                              padding: EdgeInsets.only(left: 10.w, bottom: 8.h),
                              child: Text("Gender", style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 13.sp, color: AppColors.forestGreen)),
                            ),
                            Obx(() => Row(
                              children: ["Male", "Female"].map((g) {
                                bool isSelected = selectedGender.value == g;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => selectedGender.value = g,
                                    child: NeumorphicContainer(
                                      margin: EdgeInsets.only(right: g == "Male" ? 8.w : 0),
                                      padding: EdgeInsets.symmetric(vertical: 12.h),
                                      gradient: isSelected ? LinearGradient(
                                        colors: [AppColors.primary, AppColors.mossGreen],
                                        begin: Alignment.topCenter, end: Alignment.bottomCenter
                                      ) : null,
                                      backgroundColor: isSelected ? null : AppColors.white,
                                      borderRadius: 15.r,
                                      showBorder: !isSelected,
                                      isPressed: isSelected,
                                      child: Center(
                                        child: Text(
                                          g,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: isSelected ? Colors.white : AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            )),
                            
                            SizedBox(height: 30.h),
                            Obx(() => GestureDetector(
                               onTap: _authController.isLoading.value 
                                  ? null 
                                  : () async {
                                  if(_usernameController.text.isNotEmpty && _passwordController.text.isNotEmpty) {
                                      if(_passwordController.text != _confirmPasswordController.text) {
                                          Get.snackbar("Error", "Passwords do not match");
                                          return;
                                      }
                                      
                                      _authController.isLoading.value = true;
                                      bool isAvailable = await _authController.checkUsernameAvailability(_usernameController.text);
                                      _authController.isLoading.value = false;

                                      if (isAvailable) {
                                        step.value = 2;
                                      } else {
                                        Get.snackbar("Unavailable", "This username is already taken globally",
                                            backgroundColor: Colors.orange, colorText: Colors.white);
                                      }
                                  } else {
                                      Get.snackbar("Required", "Please fill all fields");
                                  }
                               },
                               child: NeumorphicContainer(
                                 padding: EdgeInsets.symmetric(vertical: 16.h),
                                 gradient: LinearGradient(
                                   colors: [AppColors.primary, AppColors.mossGreen],
                                   begin: Alignment.topCenter, end: Alignment.bottomCenter
                                 ),
                                 borderRadius: 15.r,
                                 showBorder: false,
                                 child: Center(
                                   child: _authController.isLoading.value && step.value == 1
                                     ? SizedBox(width: 24.w, height: 24.w, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                     : Text("NEXT STEP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5))
                                 ),
                               ),
                            )),
                          ] else ...[
                            Text("Step 2 of 2", textAlign: TextAlign.center, style: TextStyle(color: AppColors.mossGreen, fontWeight: FontWeight.bold)),
                            SizedBox(height: 5.h),
                            Text("Secure your account", textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textDark)),
                            SizedBox(height: 15.h),
                            
                            // Questions Section
                            SizedBox(
                                height: 380.h, 
                                child: SingleChildScrollView(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(vertical: 10.h),
                                      child: Column(
                                          children: [
                                              _buildDropdown("Security Question 1", Icons.help_outline, _q1Controller),
                                              SizedBox(height: 12.h),
                                              _buildInput("Answer 1", Icons.vpn_key_outlined, _a1Controller),
                                              Divider(height: 25.h, color: AppColors.parchment),
                                              
                                              _buildDropdown("Security Question 2", Icons.help_outline, _q2Controller),
                                              SizedBox(height: 12.h),
                                              _buildInput("Answer 2", Icons.vpn_key_outlined, _a2Controller),
                                              Divider(height: 25.h, color: AppColors.parchment),
                                              
                                              _buildDropdown("Security Question 3", Icons.help_outline, _q3Controller),
                                              SizedBox(height: 12.h),
                                              _buildInput("Answer 3", Icons.vpn_key_outlined, _a3Controller),
                                          ]
                                      ),
                                    )
                                )
                            ),
                            
                            SizedBox(height: 25.h),
                            Obx(() => GestureDetector(
                               onTap: _authController.isLoading.value 
                                  ? null 
                                  : () {
                                      if (_q1Controller.text.isEmpty || _q2Controller.text.isEmpty || _q3Controller.text.isEmpty) {
                                          Get.snackbar("Error", "Please select all security questions");
                                          return;
                                      }
                                      _authController.register(
                                      _usernameController.text, 
                                      _passwordController.text, 
                                      _confirmPasswordController.text,
                                      _q1Controller.text, _a1Controller.text,
                                      _q2Controller.text, _a2Controller.text,
                                      _q3Controller.text, _a3Controller.text,
                                      gender: selectedGender.value,
                                  );},
                              child: NeumorphicContainer(
                                padding: EdgeInsets.symmetric(vertical: 16.h),
                                gradient: LinearGradient(
                                  colors: [AppColors.primary, AppColors.mossGreen],
                                  begin: Alignment.topCenter, end: Alignment.bottomCenter
                                ),
                                borderRadius: 15.r,
                                showBorder: false,
                                child: Center(
                                  child: _authController.isLoading.value
                                    ? SizedBox(width: 24.w, height: 24.w, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : Text(
                                        "SIGN UP", 
                                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                          color: Colors.white, 
                                          letterSpacing: 1.5,
                                          fontWeight: FontWeight.bold
                                        )
                                      ),
                                ),
                              ),
                            )),
                          ]
                        ])),
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Already have an account? ", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textDark)),
                      GestureDetector(
                        onTap: () => Get.back(),
                        child: Text("Login", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
                      )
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
          child: Text(hint, style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 13.sp)),
        ),
        NeumorphicContainer(
          borderRadius: 15.r,
          isPressed: true,
          backgroundColor: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 0.h),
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
              hintStyle: Theme.of(Get.context!).inputDecorationTheme.hintStyle
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(String hint, IconData icon, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, bottom: 5.h),
          child: Text(hint, style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 13.sp)),
        ),
        NeumorphicContainer(
          borderRadius: 15.r,
          isPressed: true,
          backgroundColor: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 0.h),
          child: DropdownButtonFormField<String>(
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: false,
              contentPadding: EdgeInsets.symmetric(vertical: 8.h),
              icon: Icon(icon, color: AppColors.primary, size: 20.sp),
            ),
            isExpanded: true,
            itemHeight: null, // Allows dynamic item height for wrapped text
            hint: Text("Select Question", style: Theme.of(Get.context!).inputDecorationTheme.hintStyle),
            style: Theme.of(Get.context!).textTheme.bodyMedium,
            value: ctrl.text.isEmpty ? null : ctrl.text,
            items: _securityQuestionsList.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Text(
                    value, 
                    maxLines: 3, 
                    overflow: TextOverflow.visible,
                    style: TextStyle(fontSize: 12.sp),
                  ),
                ),
              );
            }).toList(),
            onChanged: (newValue) {
              if (newValue != null) {
                ctrl.text = newValue;
              }
            },
          ),
        ),
      ],
    );
  }
}
