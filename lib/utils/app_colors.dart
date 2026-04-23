import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppColors {
  // --- Rich Warm Stone & Emerald Palette ---
  // Canvas / Backgrounds (deeper warm stone, NO sandy/beige)
  static const Color base = Color(0xFFD9D5CE);          // Deep warm stone - the backdrop
  static const Color creamSurface = Color(0xFFECE9E3);  // Card surface - lighter but rich
  static const Color parchment = Color(0xFFE2DEDA);     // Input / subtle inset
  static const Color warmGoldParchment = Color(0xFFD4D0C9); // Third depth tone
  static const Color white = Color(0xFFF7F5F2);         // Highlights / top layer
  static const Color lightShadow = Color(0xFFF0EDE8);
  static const Color darkShadow = Color(0xFFBBB7B1); 
  // Brand Colors - Emerald Green (JEWEL TONE)
  static const Color primary = Color(0xFF006B49);       // Rich Emerald Green
  static const Color mossGreen = Color(0xFF1A8A5F);     // Mid Emerald - for gradients
  static const Color forestGreen = Color(0xFF004A33);   // Deep Emerald - for type
  
  static const Color secondary = Color(0xFF008A5E); 
  static const Color accentGold = Color(0xFFC49A35);    // Richer gold accent
  static const Color goldenBrown = Color(0xFF8A6840);   // Darker border / detail
  
  // Design Tokens 
  static const Color borderStroke = Color(0xFF8A6840); 
  static const Color liftShadow = Color(0xFFADA9A3); 
  
  // Text Colors
  static const Color textDark = Color(0xFF1C1A18);      // Near-black
  static const Color textLight = Color(0xFF5A5550);     // Muted body text
  static const Color textWhite = Color(0xFFF7F5F2); 

  // Semantic Colors
  static const Color success = Color(0xFF006B49);
  static const Color error = Color(0xFFB71C1C);
  static const Color warn = Color(0xFFE67E00);

  // Global Theme
  static ThemeData get lightTheme {
    return ThemeData.light(useMaterial3: true).copyWith(
      primaryColor: primary,
      scaffoldBackgroundColor: base,
      colorScheme: ThemeData.light(useMaterial3: true).colorScheme.copyWith(
        primary: primary,
        surface: creamSurface,
      ),
      
      // 1. Set Default Font globally to Cormorant Garamond (Used for EVERYTHING)
      textTheme: GoogleFonts.cormorantGaramondTextTheme().copyWith(
        // Headings - Bold / SemiBold
        displayLarge: GoogleFonts.cormorantGaramond(color: textDark, fontWeight: FontWeight.bold, fontSize: 36.sp),
        displayMedium: GoogleFonts.cormorantGaramond(color: textDark, fontWeight: FontWeight.bold, fontSize: 30.sp),
        titleLarge: GoogleFonts.cormorantGaramond(color: textDark, fontWeight: FontWeight.bold, fontSize: 24.sp),
        titleMedium: GoogleFonts.cormorantGaramond(color: textDark, fontWeight: FontWeight.w600, fontSize: 20.sp),
        
        // Body - Medium/Regular (Cormorant is thin, so we boost weight slightly for body)
        bodyLarge: GoogleFonts.cormorantGaramond(color: textDark, fontSize: 20.sp, fontWeight: FontWeight.w500, letterSpacing: 0.3), 
        bodyMedium: GoogleFonts.cormorantGaramond(color: textDark, fontSize: 18.sp, fontWeight: FontWeight.w500, height: 1.4),
        bodySmall: GoogleFonts.cormorantGaramond(color: textDark, fontSize: 16.sp, fontWeight: FontWeight.w500, height: 1.4),
        labelLarge: GoogleFonts.cormorantGaramond(color: textWhite, fontWeight: FontWeight.bold, fontSize: 16.sp),
      ),
      
      // 2. Primary Text Theme
      primaryTextTheme: GoogleFonts.cormorantGaramondTextTheme(), 

      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: textLight,
        indicatorColor: primary,
        labelStyle: GoogleFonts.cormorantGaramond(fontWeight: FontWeight.bold, fontSize: 18.sp),
        unselectedLabelStyle: GoogleFonts.cormorantGaramond(fontWeight: FontWeight.w500, fontSize: 18.sp),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) return primary;
          return null;
        }),
        checkColor: MaterialStateProperty.all(textWhite),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.r)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: base,
        titleTextStyle: GoogleFonts.cormorantGaramond(color: textDark, fontWeight: FontWeight.bold, fontSize: 26.sp),
        contentTextStyle: GoogleFonts.cormorantGaramond(color: textDark, fontSize: 20.sp, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: GoogleFonts.cormorantGaramond(fontWeight: FontWeight.bold, fontSize: 16.sp),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: textWhite,
          elevation: 4,
          shadowColor: primary.withOpacity(0.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
          padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 28.w),
          textStyle: GoogleFonts.cormorantGaramond(fontWeight: FontWeight.bold, fontSize: 20.sp, letterSpacing: 0.5),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: base,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cormorantGaramond(
          color: textDark, 
          fontWeight: FontWeight.bold, 
          fontSize: 26.sp
        ),
        iconTheme: IconThemeData(color: primary, size: 24.sp),
      ),
      dividerTheme: DividerThemeData(
        color: darkShadow.withOpacity(0.4),
        thickness: 1.h,
        space: 30.h,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: GoogleFonts.cormorantGaramond(color: textLight.withOpacity(0.5), fontSize: 18.sp, fontWeight: FontWeight.w500),
        prefixIconColor: primary,
        iconColor: primary,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 20.w),
      ),
    );
  }
}
