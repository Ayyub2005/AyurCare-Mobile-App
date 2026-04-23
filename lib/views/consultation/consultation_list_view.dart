import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/consultation_controller.dart';
import 'package:ayurcare_app/views/widgets/neumorphic_container.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:http/http.dart' as http;
import 'package:ayurcare_app/services/api_constants.dart';
import 'dart:convert';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/utils/responsive.dart';

class ConsultationListView extends StatelessWidget {
  ConsultationListView({Key? key}) : super(key: key);
  
  final ConsultationController _controller = Get.put(ConsultationController());
  final Color baseColor = AppColors.base;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: baseColor,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(68.h),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.forestGreen, AppColors.primary, AppColors.mossGreen],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.forestGreen.withOpacity(0.35),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Builder(
              builder: (ctx) => Padding(
                padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 14.h),
                child: Row(
                  children: [
                    // Left Brand Icon
                    Container(
                      width: 38.w,
                      height: 38.w,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(Icons.spa, color: Colors.white, size: 20.sp),
                    ),
                    Expanded(
                      child: Text(
                        "Consultations",
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 22.sp,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Obx(() => _buildAppBarBtn(
                      icon: Icons.refresh_rounded,
                      onTap: () => _controller.loadPrepSheets(),
                      tooltip: "Refresh",
                      isLoading: _controller.isLoading.value,
                    )),
                    SizedBox(width: 8.w),
                    _buildAppBarBtn(
                      icon: Icons.bug_report_outlined,
                      onTap: () => _showSimulationDialog(context),
                      tooltip: "Simulate Scan",
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width > 1000 ? 900 : MediaQuery.of(context).size.width * 0.95),
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: EdgeInsets.fromLTRB(Responsive.sidePadding(), 15.h, Responsive.sidePadding(), 5.h),
                child: NeumorphicContainer(
                  padding: EdgeInsets.symmetric(horizontal: 15.w),
                  borderRadius: 12.r,
                  isPressed: true,
                  child: TextField(
                    onChanged: (val) => _controller.searchText.value = val,
                    decoration: InputDecoration(
                      hintText: "Search your clinical history...",
                      hintStyle: TextStyle(color: Colors.grey, fontSize: 13.sp),
                      border: InputBorder.none,
                      icon: Icon(Icons.search, color: AppColors.primary, size: 20.sp),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await _controller.loadPrepSheets();
                  },
                  child: Obx(() {
                    final sheets = _controller.filteredPrepSheets;
                    
                    if (sheets.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.6,
                            child: Center(
                              child: Padding(
                                padding: EdgeInsets.all(20.w),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                     NeumorphicContainer(
                                       width: 80.w, height: 80.w, borderRadius: 40.w,
                                       child: Icon(sheets.isEmpty && _controller.searchText.value.isNotEmpty ? Icons.search_off : Icons.medical_services, size: 40.sp, color: Colors.grey),
                                     ),
                                     SizedBox(height: 25.h),
                                     Text(
                                       _controller.searchText.value.isNotEmpty ? "No results found" : "No Clinical History Found", 
                                       style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.grey[700])
                                     ),
                                     SizedBox(height: 10.h),
                                     Text(
                                       _controller.searchText.value.isNotEmpty 
                                          ? "Try searching for a different condition."
                                          : "Only consultations verified by a practitioner\nwill appear in your professional history.", 
                                       textAlign: TextAlign.center,
                                       style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600], fontSize: 12.sp),
                                     ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    return ListView.builder(
                      padding: EdgeInsets.all(Responsive.sidePadding()),
                      itemCount: sheets.length,
                      itemBuilder: (context, index) {
                        var sheet = sheets[index];
                        
                        // LOGIC GATE: Only show records that have entered the clinical lifecycle (Scanned or Verified)
                        // If it's a raw draft with no scan, it stays in the Chat history, not here.
                        bool isVerified = (sheet['is_verified'] == 1) || (sheet['confirmed_diagnosis']?.isNotEmpty ?? false) || (sheet['generated_advice']?.isNotEmpty ?? false);
                        bool isValidated = (sheet['is_validated'] == 1);

                        // GATING: We show records that are either officially flagged as verified,
                        // or contain professional diagnosis/advice (Auto-Verification Fallback).
                        if (!isVerified) return const SizedBox.shrink();

                        String dateSource = (isValidated && sheet['validated_at'] != null) ? sheet['validated_at'] : sheet['created_at'];
                        String date;
                        try {
                          // Try standard ISO parsing first
                          date = DateFormat('MMM d, y, HH:mm').format(DateTime.parse(dateSource));
                        } catch (e) {
                          try {
                            // Hand-tooling a parser for the custom clinical format: YYYYMMDD_HHMMSS
                            // Example: 20260416_215259
                            if (dateSource.length >= 15 && dateSource.contains('_')) {
                              final parts = dateSource.split('_');
                              final d = parts[0]; // 20260416
                              final t = parts[1]; // 215259
                              
                              final year = int.parse(d.substring(0, 4));
                              final month = int.parse(d.substring(4, 6));
                              final day = int.parse(d.substring(6, 8));
                              final hour = int.parse(t.substring(0, 2));
                              final minute = int.parse(t.substring(2, 4));
                              
                              final parsedDate = DateTime(year, month, day, hour, minute);
                              date = DateFormat('MMM d, y, HH:mm').format(parsedDate);
                            } else {
                              date = "Just now";
                            }
                          } catch (_) {
                            date = "Recently";
                          }
                        }
                        
                        return Container(
                          margin: EdgeInsets.only(bottom: 15.h),
                          child: NeumorphicContainer(
                            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                            borderRadius: 15.r,
                            child: Row(
                              children: [
                                // Status Icon
                                NeumorphicContainer(
                                  width: 40.w, height: 40.w, borderRadius: 20.w,
                                  isPressed: true, 
                                  child: Icon(
                                    isValidated ? Icons.check_circle : (isVerified ? Icons.pending_outlined : Icons.picture_as_pdf_outlined),
                                    color: isValidated ? AppColors.success : (isVerified ? Colors.blue : Colors.orange),
                                    size: 20.sp,
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                // Information
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        (sheet['confirmed_diagnosis']?.toUpperCase() ?? 'CLINICAL RECORD'),
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.bold, 
                                          color: isValidated ? AppColors.forestGreen : Colors.blue[800], 
                                          fontSize: 12.sp, // Slightly smaller for better fit
                                          letterSpacing: 0.5
                                        ),
                                        maxLines: 2, overflow: TextOverflow.visible, // Allow wrap for medical terms
                                      ),
                                      SizedBox(height: 2.h),
                                      Text(date, style: TextStyle(color: Colors.grey.shade600, fontSize: 11.sp)),
                                      SizedBox(height: 6.h),
                                      Row(
                                        children: [
                                          Icon(
                                            isValidated ? Icons.check_circle : Icons.verified_user, 
                                            size: 13.sp, 
                                            color: isValidated ? AppColors.success : Colors.blue[800]
                                          ),
                                          SizedBox(width: 4.w),
                                          Expanded(
                                            child: Text(
                                              isValidated ? "VALIDATED & FINISHED" : "OFFICIALLY VERIFIED", 
                                              style: TextStyle(
                                                color: isValidated ? AppColors.success : Colors.blue[800], 
                                                fontWeight: FontWeight.bold, 
                                                fontSize: 10.sp,
                                                letterSpacing: 0.3
                                              ),
                                              maxLines: 2, overflow: TextOverflow.visible, // Allow wrap
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                // Actions
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                     Obx(() => GestureDetector(
                                         onTap: () => _controller.pdfLoadingStates.containsKey(sheet['qr_payload']) ? null : _controller.viewPrepSheetPdf(sheet['qr_payload']),
                                         child: NeumorphicContainer(
                                           width: 32.w, height: 32.w, borderRadius: 8.r,
                                           child: _controller.pdfLoadingStates.containsKey(sheet['qr_payload']) 
                                             ? SizedBox(width: 12.w, height: 12.w, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.pink))
                                             : Icon(Icons.picture_as_pdf_outlined, color: Colors.red, size: 18.sp),
                                         ),
                                      )),
                                     SizedBox(width: 10.w),
                                     GestureDetector(
                                       onTap: () => Get.toNamed('/consultation_detail', arguments: sheet),
                                       child: NeumorphicContainer(
                                         padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                                         borderRadius: 12.r,
                                         backgroundColor: isValidated ? AppColors.primary : AppColors.success,
                                         showBorder: false,
                                         child: Text(
                                           isValidated ? "VIEW" : "VALIDATE", 
                                           style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 11.sp, fontWeight: FontWeight.bold)
                                         ),
                                       ),
                                     )
                                  ],
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBarBtn({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Tooltip(
        message: tooltip ?? "",
        child: Container(
          width: 38.w,
          height: 38.w,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: Colors.white.withOpacity(0.35), width: 1.2),
          ),
          child: isLoading
            ? Padding(
                padding: EdgeInsets.all(10.w),
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : Icon(icon, color: Colors.white, size: 20.sp),
        ),
      ),
    );
  }

  Widget _buildNeuIconBtn(IconData icon, VoidCallback onPressed, {bool isLoading = false}) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: NeumorphicContainer(
        width: 40.w,
        height: 40.w,
        borderRadius: 20.w,
        backgroundColor: baseColor,
        child: isLoading 
            ? Padding(padding: EdgeInsets.all(10.w), child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
            : Icon(icon, color: AppColors.primary, size: 20.sp),
      ),
    );
  }

  void _showSimulationDialog(BuildContext context) {
    final txtCtrl = TextEditingController();
    Get.defaultDialog(
      title: "Simulate Doctor Scan",
      titleStyle: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      content: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w),
            child: Text("Enter the QR Code Payload (AYUR-...) to simulate a 3rd party scan:", 
                 style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
          ),
          SizedBox(height: 15.h),
          NeumorphicContainer(
            isPressed: true,
            borderRadius: 10.r,
            padding: EdgeInsets.symmetric(horizontal: 15.w),
            child: TextField(
              controller: txtCtrl, 
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(hintText: "AYUR-xxx", border: InputBorder.none)
            ),
          ),
        ],
      ),
      textConfirm: "Simulate Scan",
      confirmTextColor: Colors.white,
      onConfirm: () async {
        if (txtCtrl.text.isEmpty) return;
        Get.back();
        
        try {
           var res = await http.post(
             Uri.parse("${ApiConstants.baseUrl}/api/mark_verified/${txtCtrl.text.trim().replaceAll('AYUR-', '')}"),
             headers: {"Content-Type": "application/json"},
           );
           
           if (res.statusCode == 200) {
             Get.snackbar("Success", "Backend marked as scanned! Now refresh the list.");
             _controller.loadPrepSheets();
           } else {
             Get.snackbar("Error", "Backend failed: \${res.body}");
           }
        } catch (e) {
          Get.snackbar("Error", "Connection error: \$e");
        }
      }
    );
  }
}
