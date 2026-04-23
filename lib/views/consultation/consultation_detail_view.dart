import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:ayurcare_app/controllers/consultation_controller.dart';
import 'package:ayurcare_app/views/widgets/neumorphic_container.dart';
import 'dart:io';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/utils/responsive.dart';

class ConsultationDetailView extends StatelessWidget {
  ConsultationDetailView({Key? key}) : super(key: key);

  final ConsultationController _controller = Get.find<ConsultationController>();
  final Color baseColor = AppColors.base;

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> sheet = Get.arguments;
    final int id = sheet['id'];

    return Scaffold(
        backgroundColor: baseColor,
        appBar: AppBar(
          title: Text("Details", style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold)),
          backgroundColor: baseColor,
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: AppColors.primary),
        ),
        body: Obx(() {
          // REACTIVE BOUNDING: Dynamically pull the latest state within the Obx loop
          final currentSheet = _controller.prepSheets.firstWhere((s) => s['id'] == id, orElse: () => sheet);
          
          final bool isVerified = (currentSheet['is_verified'] == 1) || (currentSheet['confirmed_diagnosis']?.isNotEmpty ?? false) || (currentSheet['generated_advice']?.isNotEmpty ?? false);
          final bool isValidated = currentSheet['is_validated'] == 1;
          final String diag = currentSheet['confirmed_diagnosis'] ?? '';
          final String pNotes = currentSheet['practitioner_notes'] ?? (currentSheet['clinical_notes'] ?? '');
          final String createdAt = currentSheet['created_at'];

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 800.w),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                    horizontal: Responsive.sidePadding(), vertical: 20.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Practitioner Outcome (Only visible once FULLY VERIFIED/SIGNED by doctor)
                    if (isVerified) ...[
                      NeumorphicContainer(
                        width: double.infinity,
                        borderRadius: 15.r,
                        backgroundColor: Colors.blue.withOpacity(0.05),
                        padding: EdgeInsets.all(15.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.verified_user, color: Colors.blue, size: 20.sp),
                                SizedBox(width: 10.w),
                                Text("Practitioner Review", style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.blue[800])),
                              ],
                            ),
                            Divider(height: 20.h),
                            if (diag.isNotEmpty) ...[
                               Text("CONFIRMED DIAGNOSIS", style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.blue[600], letterSpacing: 1)),
                               SizedBox(height: 4.h),
                               Text(diag, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                               SizedBox(height: 15.h),
                            ],
                            if (pNotes.isNotEmpty) ...[
                               Text("CLINICAL NOTES", style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.blue[600], letterSpacing: 1)),
                               SizedBox(height: 4.h),
                               Text(pNotes, style: Theme.of(context).textTheme.bodyMedium),
                            ],
                            if (diag.isEmpty && pNotes.isEmpty) ...[
                               Text("CONSULTATION COMPLETE", style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.blue[600], letterSpacing: 1)),
                               SizedBox(height: 4.h),
                               Text("The practitioner has signed off on this record. No specific diagnosis or notes were provided.", 
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic, color: Colors.grey[700])),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 25.h),
                    ],

                    // Upload/Action Section
                    if (!isValidated) ...[
                      if (_controller.isWindowOpen(createdAt)) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("PRESCRIPTION SCAN (REQUIRED)", style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.grey[600], letterSpacing: 1)),
                            SizedBox(height: 10.h),
                            Wrap(
                              spacing: 15.w,
                              runSpacing: 15.w,
                              children: [
                                ..._controller.selectedImagePaths.asMap().entries.map((entry) {
                                  int idx = entry.key;
                                  String path = entry.value;
                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      NeumorphicContainer(
                                        padding: EdgeInsets.all(5.w),
                                        borderRadius: 15.r,
                                        width: 100.w,
                                        height: 100.w,
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(10.r),
                                          child: Image.file(File(path), fit: BoxFit.cover),
                                        ),
                                      ),
                                      Positioned(
                                        top: -8, right: -8,
                                        child: GestureDetector(
                                          onTap: () => _controller.removeImage(idx),
                                          child: Container(
                                            padding: EdgeInsets.all(4),
                                            decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                            child: Icon(Icons.close, size: 14.sp, color: Colors.white),
                                          ),
                                        ),
                                      )
                                    ],
                                  );
                                }).toList(),
                                GestureDetector(
                                  onTap: _controller.pickImage,
                                  child: NeumorphicContainer(
                                    width: 100.w, height: 100.w,
                                    borderRadius: 15.r,
                                    child: Center(child: Icon(Icons.add, size: 40.sp, color: Colors.grey)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 20.h),
                        NeumorphicContainer(
                          isPressed: true,
                          borderRadius: 15.r,
                          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 5.h),
                          child: TextField(
                            controller: _controller.feedbackController,
                            style: Theme.of(context).textTheme.bodyMedium,
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: "Review your consultation notes...",
                              hintStyle: Theme.of(context).inputDecorationTheme.hintStyle,
                            ),
                            maxLines: 3,
                          ),
                        ),
                        SizedBox(height: 30.h),
                        GestureDetector(
                          onTap: (!_controller.isLoading.value && isVerified) 
                            ? () => _controller.submitConsultation(id) 
                            : null,
                          child: NeumorphicContainer(
                            backgroundColor: (!_controller.isLoading.value && isVerified) 
                                ? AppColors.primary 
                                : Colors.grey.shade400,
                            borderRadius: 30.w,
                            padding: EdgeInsets.symmetric(vertical: 15.h),
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Center(
                                child: _controller.isLoading.value
                                  ? SizedBox(width: 18.w, height: 18.w, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : Text(isVerified ? "SUBMIT & VALIDATE" : "AWAITING PRACTITIONER SIGN-OFF",
                                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                        letterSpacing: 1,
                                        color: isVerified ? Colors.white : Colors.white70
                                      )),
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        NeumorphicContainer(
                          padding: EdgeInsets.all(15.w),
                          borderRadius: 15.r,
                          backgroundColor: Colors.red.shade50,
                          child: Text("Expired (3 days passed)", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.red)),
                        ),
                      ]
                    ] else ...[
                      // Validated state
                      NeumorphicContainer(
                        padding: EdgeInsets.all(15.w),
                        borderRadius: 15.r,
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green, size: 24.sp),
                            SizedBox(width: 10.w),
                            Text("This case is validated.", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.green, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),
                      Text("Final Feedback:", style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                      SizedBox(height: 5.h),
                      Text("${currentSheet['feedback'] ?? 'None provided.'}", style: Theme.of(context).textTheme.bodyMedium),
                    ],
                    SizedBox(height: 30.h),
                  ],
                ),
              ),
            ),
          );
        }),
    );
  }
}