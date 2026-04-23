import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:ayurcare_app/binding.dart';
import 'package:ayurcare_app/views/auth/login_view.dart';
import 'package:ayurcare_app/views/auth/signup_view.dart';
import 'package:ayurcare_app/views/auth/forgot_password_view.dart';
import 'package:ayurcare_app/views/profile/profile_view.dart';
import 'package:ayurcare_app/views/root_view.dart';
import 'package:ayurcare_app/views/consultation/consultation_detail_view.dart';
import 'package:ayurcare_app/views/splash_view.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:ayurcare_app/utils/app_colors.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) {
    runApp(AyurCareApp());
  });
}

class AyurCareApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690), // Standard mobile design size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) {
        return GetMaterialApp(
          title: 'AyurCare Platform',
          debugShowCheckedModeBanner: false,
          theme: AppColors.lightTheme,
          initialBinding: InitialBinding(),
          initialRoute: '/splash',
          getPages: [
            GetPage(name: '/splash', page: () => SplashView()),
            GetPage(name: '/login', page: () => LoginView()),
            GetPage(name: '/signup', page: () => SignupView()),
            GetPage(name: '/forgot_password', page: () => ForgotPasswordView()),
            GetPage(name: '/home', page: () => RootView()),
            GetPage(name: '/profile', page: () => ProfileView()),
            // Consultation Views
            GetPage(name: '/consultation_detail', page: () => ConsultationDetailView()),
            GetPage(name: '/consultation', page: () => RootView()), 
          ],
        );
      },
    );
  }
}
