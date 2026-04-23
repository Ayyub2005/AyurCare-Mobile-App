import 'package:flutter/material.dart';
import 'package:get/get.dart';

class Responsive {
  static bool isTablet() => Get.width >= 600;
  static bool isMobile() => Get.width < 600;

  static double sidePadding() => isTablet() ? 40.0 : 20.0;
  
  static double scale(double size) {
    if (isTablet()) return size * 1.2;
    if (Get.width < 360) return size * 0.9; // Small phones
    return size;
  }
}
