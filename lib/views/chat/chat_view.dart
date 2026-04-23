import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/chat_controller.dart';
import 'package:ayurcare_app/views/widgets/neumorphic_container.dart';
import 'package:intl/intl.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:ayurcare_app/utils/responsive.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:ayurcare_app/utils/app_colors.dart';

class ChatView extends StatelessWidget {
  final ChatController controller = Get.put(ChatController());
  final Color baseColor = AppColors.base;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: baseColor,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(68.h),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.forestGreen, AppColors.primary, AppColors.mossGreen],
              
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
                  // Drawer button
                  _buildAppBarBtn(
                    icon: Icons.menu,
                    onTap: () => Scaffold.of(context).openDrawer(),
                  ),
                  // Title
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.spa, size: 19.sp, color: Colors.white.withOpacity(0.9)),
                        SizedBox(width: 7.w),
                        Text(
                          "AyurCare",
                          style: Theme.of(Get.context!).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22.sp,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Action buttons
                  Obx(() => _buildAppBarBtn(
                    icon: Icons.picture_as_pdf_outlined,
                    onTap: () => controller.generatePrepSheet(),
                    tooltip: "Prep Sheet",
                    isLoading: controller.isGeneratingPrepSheet.value,
                  )),
                  SizedBox(width: 8.w),
                  Obx(() => _buildAppBarBtn(
                    icon: Icons.refresh_rounded,
                    onTap: () => controller.refreshChat(),
                    tooltip: "Refresh",
                    isLoading: controller.isLoading.value,
                  )),
                ],
              ),
            ), // Padding
          ), // Builder
          ), // SafeArea
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width > 1000 ? 900 : MediaQuery.of(context).size.width * 0.95),
          child: Column(
            children: [
          Obx(() => controller.isGeneratingPrepSheet.value 
              ? LinearProgressIndicator(color: AppColors.primary, backgroundColor: baseColor) 
              : SizedBox.shrink()),
              
          Expanded(
            child: Obx(() {
                 if (controller.isLoading.value && controller.currentMessages.isEmpty) {
                   return Center(child: CircularProgressIndicator(color: AppColors.primary));
                 }
                 if (controller.currentConversationId.value == null && controller.currentMessages.isEmpty) {
                   return _buildWelcomeScreen();
                 }
                 
                 return ListView.builder(
                  controller: controller.scrollController,
                  padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 20.h),
                  itemCount: controller.currentMessages.length + (controller.isLoading.value ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == controller.currentMessages.length) {
                       return Obx(() => controller.isLoading.value ? Padding(
                         padding: EdgeInsets.symmetric(vertical: 6.h),
                         child: Row(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                             Padding(
                               padding: EdgeInsets.only(top: 8.h),
                               child: Icon(Icons.spa, size: 20.sp, color: AppColors.primary),
                             ),
                             Container(
                               padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
                               child: Row(
                                 children: [
                                   SizedBox(
                                     height: 14.sp,
                                     width: 14.sp,
                                     child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                   ),
                                   SizedBox(width: 10.w),
                                   Text("AyurCare is typing...", 
                                     style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(
                                       color: Colors.grey.shade600, 
                                       fontStyle: FontStyle.italic
                                     )
                                   ),
                                 ],
                               ),
                             ),
                           ],
                         ),
                       ) : SizedBox.shrink());
                    }
                    return _buildMessageBubble(controller.currentMessages[index]);
                  },
                );
            }),
          ),
          _buildInputArea(),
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

  // Keep old method for non-appbar usage if needed
  Widget _buildNeuIconBtn(IconData icon, VoidCallback onPressed, {String? tooltip, bool isLoading = false}) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Tooltip(
        message: tooltip ?? "",
        child: NeumorphicContainer(
          width: 40.w,
          height: 40.w,
          borderRadius: 20.w,
          backgroundColor: baseColor,
          child: isLoading 
            ? Padding(padding: EdgeInsets.all(10.w), child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
            : Icon(icon, color: AppColors.primary, size: 20.sp),
        ),
      ),
    );
  }

  Widget _buildWelcomeScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Obx(() => controller.isKeyboardOpen.value ? const SizedBox(height: 15) : SizedBox.shrink()),
          Obx(() => NeumorphicContainer(
            width: controller.isKeyboardOpen.value ? 120.w : 150.w,
            height: controller.isKeyboardOpen.value ? 120.w : 150.w,
            borderRadius: 75.w,
            child: Icon(Icons.self_improvement, size: 80.sp, color: AppColors.primary),
          )),
          SizedBox(height: 10.h),
          Obx(() => SizedBox(height: controller.isKeyboardOpen.value ? 10.h : 30.h,)),
          Text(
            "Namaste",
            style: Theme.of(Get.context!).textTheme.displayMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10.h),
          Text(
            "Your Ayurvedic Journey Starts Here",
            style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(color: AppColors.textLight),
          ),
          SizedBox(height: 40.h),
          Obx(() => !controller.isKeyboardOpen.value ? GestureDetector(
            onTap: controller.isLoading.value ? null : () => controller.startNewConversation(),
            child: NeumorphicContainer(
              padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 15.h),
              borderRadius: 30.w,
              backgroundColor: AppColors.primary,
              showBorder: false,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  controller.isLoading.value 
                    ? SizedBox(width: 20.w, height: 20.w, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Icon(Icons.add_circle_outline, color: Colors.white, size: 20.sp),
                  SizedBox(width: 10.w),
                  Text(controller.isLoading.value ? "Starting..." : "Start Conversation", style: Theme.of(Get.context!).textTheme.labelLarge),
                ],
              ),
            ),
          ) : SizedBox.shrink()),
        ],
      ),
    );
  }


  Widget _buildMessageBubble(dynamic msg) {
    bool isUser = msg.isUser;

    if (!isUser) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bot icon
            Padding(
              padding: EdgeInsets.only(top: 4.h, right: 12.w),
              child: Container(
                width: 28.w, height: 28.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppColors.primary.withOpacity(0.25), width: 2 ),
                ),
                child: Center(child: Icon(Icons.spa, size: 16.sp, color: AppColors.primary,)),
              ),
            ),
            // Inline markdown content
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarkdownBody(
                    data: _formatAiResponse(msg.message),
                    shrinkWrap: true,
                    styleSheet: MarkdownStyleSheet(
                      p: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(
                        height: 1.55, color: AppColors.textDark, fontSize: 16.sp),
                      h1: Theme.of(Get.context!).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold, color: AppColors.forestGreen, fontSize: 20.sp),
                      h2: Theme.of(Get.context!).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16.sp),
                      h3: Theme.of(Get.context!).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold, color: AppColors.mossGreen, fontSize: 16.sp),
                      strong: TextStyle(fontWeight: FontWeight.bold, color: AppColors.forestGreen),
                      listBullet: TextStyle(color: AppColors.primary, fontSize: 16.sp),
                      blockSpacing: 10.0,
                      listIndent: 16.0,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Align(
                      alignment: AlignmentGeometry.centerRight,
                      child: Text(
                        DateFormat('HH:mm').format(msg.timestamp),
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // User message — keep the bubble
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: NeumorphicContainer(
              borderRadius: 10.r,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
              gradient: LinearGradient(
                colors: [AppColors.parchment, AppColors.warmGoldParchment],
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.message,
                    style: Theme.of(Get.context!).textTheme.bodySmall?.copyWith(
                        fontSize: 16.sp,color: AppColors.textDark, height: 1.45),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: Align(
                          alignment: AlignmentGeometry.centerRight,
                          child: Text(
                            DateFormat('HH:mm').format(msg.timestamp),
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.textLight,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: 12.h, left: 10.w),
            child: CircleAvatar(
              radius: 14.w,
              backgroundColor: AppColors.primary.withOpacity(0.1),
              child: Container(
                width: 30.w, height: 30.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(15.r),
                  border: Border.all(color: AppColors.primary.withOpacity(0.25), width: 2),
                ),
                child: Icon(Icons.person, size: 19.sp, color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatAiResponse(String text) {
    // Detect question sentences and wrap them in bold markdown
    return text.replaceAllMapped(RegExp(r'([^.!?\n]+?\?)'), (match) {
      String question = match.group(1)!;
      // Trimming to avoid bolding leading spaces
      String leadingSpace = question.startsWith(' ') ? ' ' : '';
      String coreQuestion = question.trim();
      
      // If already bolded (starts and ends with **), return original
      if (coreQuestion.startsWith('**') && coreQuestion.endsWith('**')) {
        return question;
      }
      return '$leadingSpace**$coreQuestion**';
    });
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.only(bottom: 10,top: 10),
      color: baseColor,
      child: Row(
        children: [
          Expanded(
            child: NeumorphicContainer(
              height: 55.w,
              backgroundColor: AppColors.creamSurface,
              isPressed: true, 
              borderRadius: 15.w,
              padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 0.h),
              child: TextField(
                controller: controller.messageController,
                style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontSize: 16.sp),
                decoration: InputDecoration(
                  hintText: "Ask about your health...",
                  hintStyle: TextStyle(fontSize: 15.sp, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                ),
                onSubmitted: (_) => controller.sendMessage(),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Obx(() => GestureDetector(
            onTap: controller.isLoading.value ? null : () => controller.sendMessage(),
            child: NeumorphicContainer(
              width: 44.w, height: 44.w, borderRadius: 22.w,
              backgroundColor: AppColors.primary, 
              showBorder: false,
              child: controller.isLoading.value 
                   ? Padding(padding: EdgeInsets.all(12.w), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                   : Icon(Icons.send, color: Colors.white, size: 18.sp),
            ),
          )),
        ],
      ),
    );
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null) return "";
    try {
      final date = DateTime.parse(isoDate);
      return DateFormat('MMM d').format(date);
    } catch (e) {
      return "";
    }
  }
}
