import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/views/chat/chat_view.dart';
import 'package:ayurcare_app/views/consultation/consultation_list_view.dart';
import 'package:ayurcare_app/views/profile/profile_view.dart';
import 'package:ayurcare_app/controllers/profile_controller.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/views/widgets/neumorphic_container.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/controllers/chat_controller.dart';
import 'package:intl/intl.dart';

class RootView extends StatefulWidget {
  @override
  _RootViewState createState() => _RootViewState();
}

class _RootViewState extends State<RootView> {
  int _currentIndex = 0;
  final Color baseColor = AppColors.base;
  final ChatController chatController = Get.put(ChatController());

  @override
  void initState() {
    super.initState();
    // Check for initial index in arguments
    if (Get.arguments != null && Get.arguments is Map && Get.arguments.containsKey('index')) {
      _currentIndex = Get.arguments['index'];
    }
  }
  
  final List<Widget> _pages = [
    ChatView(),
    ConsultationListView(),
    ProfileView(),
  ];

  @override
  DateTime? currentBackPressTime;

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        DateTime now = DateTime.now();
        if (currentBackPressTime == null || 
            now.difference(currentBackPressTime!) > Duration(seconds: 2)) {
          currentBackPressTime = now;
          Get.snackbar(
            "Exit", 
            "Press back again to exit",
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.black87,
            colorText: Colors.white,
            duration: Duration(seconds: 2),
            margin: EdgeInsets.all(20),
            borderRadius: 20
          );
          return Future.value(false);
        }
        return Future.value(true);
      },
      child: Scaffold(
        backgroundColor: baseColor,
        drawer: _buildHistoryDrawer(),
        body: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
        bottomNavigationBar: Container(
          color: baseColor,
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min, // Ensure it doesn't take full height
              children: [
                Center( // Center horizontally
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 600.w),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Expanded(child: _buildNavItem(0, Icons.chat_bubble_outline, "Chat")),
                        Expanded(child: _buildNavItem(1, Icons.assignment_outlined, "Consultation")),
                        Expanded(child: _buildNavItem(2, Icons.person_outline, "Profile")),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () async {
        if (_currentIndex == 2 && index != 2) {
          // Check for unsaved changes logic
          if (Get.isRegistered<ProfileController>()) {
             final profileCtrl = Get.find<ProfileController>();
             if (profileCtrl.hasChanges) {
                  bool? shouldSwitch = await Get.defaultDialog<bool>(
                   title: "Unsaved Changes",
                   titlePadding: EdgeInsets.only(top: 20.h, bottom: 10.h),
                   contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                   middleText: "You have unsaved changes. Do you want to save them before leaving?",
                   backgroundColor: baseColor,
                   
                   actions: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 10.h),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Get.back(result: false), // Cancel (Stay)
                              child: Text("Cancel", style: TextStyle(color: AppColors.primary)),
                            ),
                            SizedBox(width: 8.w),
                            TextButton(
                              onPressed: () {
                                profileCtrl.resetProfile(); // Reset changes
                                Get.back(result: true); // Discard (Leave)
                              },
                              child: Text("Discard", style: TextStyle(color: Colors.redAccent)),
                            ),
                            SizedBox(width: 8.w),
                            TextButton(
                              onPressed: () async {
                                 bool success = await profileCtrl.saveProfile(showSnackbar: false);
                                 if (success) {
                                   Get.back(result: true); // Save success (Leave)
                                 }
                              },
                              child: Text("Save", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      )
                   ]
                 );
                 
                 if (shouldSwitch != true) return; // Stay on profile
             }
          }
        }
      
        setState(() {  
          _currentIndex = index;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NeumorphicContainer(
            width: 50.w, height: 50.w, borderRadius: 25.w,
            isPressed: isSelected, 
            backgroundColor: AppColors.parchment,
            borderColor: isSelected ? AppColors.primary : AppColors.goldenBrown,
            child: Icon(
              icon, 
              color: isSelected ? AppColors.primary : Colors.grey.shade700,
              size: 24.sp,
            ),
          ),
          SizedBox(height:6.h),
          Text(
            label, 
            softWrap: false,
            overflow: TextOverflow.visible,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 13.sp,
              color: isSelected ? AppColors.primary : Colors.grey,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500
            )
          )
        ],
      ),
    );
  }

  Widget _buildHistoryDrawer() {
    return Drawer(
      backgroundColor: AppColors.parchment,
      child: Column(
        children: [
          // 1. Header with App Name & Clear All
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 20.h, 15.w, 0.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.spa, color: AppColors.primary, size: 24.sp),
                          SizedBox(width: 10.w),
                          Text(
                            "AyurCare",
                            style: Theme.of(Get.context!).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              fontSize: 23.sp
                            ),
                          ),
                        ],
                      ),
                      Obx(() => chatController.conversations.isNotEmpty 
                        ? IconButton(
                            icon: Icon(Icons.delete_sweep_outlined, size: 22.sp, color: Colors.red),
                            onPressed: () => _confirmClearHistory(),
                            tooltip: "Clear All",
                          ) 
                        : SizedBox.shrink()),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 15.w),
                  child: Divider(thickness: 2, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          // 2. New Chat Button - Prominent & Sleek
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 5.h),
            child: Obx(() => GestureDetector(
              onTap: chatController.isLoading.value ? null : () async {
                await chatController.startNewConversation();
                Get.back();
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 16.h),
                decoration: BoxDecoration(
                  color: AppColors.goldenBrown,
                  borderRadius: BorderRadius.circular(15.r),
                  border: Border.all(style: BorderStyle.none),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.goldenBrown.withOpacity(0.3),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    chatController.isLoading.value 
                      ? SizedBox(width: 22.w, height: 22.w, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Icon(Icons.add_circle, color: Colors.white, size: 24.sp),
                    SizedBox(width: 12.w),
                    Text(
                      "New Conversation",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16.sp,
                        letterSpacing: 0.2
                      ),
                    ),
                  ],
                ),
              ),
            )),
          ),

          // 3. Chat History List
          Expanded(
            child: Obx(() {
              if (chatController.conversations.isEmpty) {
                return Center(
                  child: Text(
                    "No recent chats",
                    style: TextStyle(color: Colors.grey.shade500, fontStyle: FontStyle.italic),
                  ),
                );
              }
              return ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                itemCount: chatController.conversations.length,
                itemBuilder: (context, index) {
                  var conv = chatController.conversations[index];
                  bool isActive = conv['id'] == chatController.currentConversationId.value;
                  
                  return Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: GestureDetector(
                      onTap: () {
                        Get.back();
                        chatController.selectConversation(conv['id']);
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                        decoration: BoxDecoration(
                          color: isActive ? AppColors.primary : Colors.white.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: isActive ? Colors.transparent : AppColors.goldenBrown.withOpacity(0.9),
                            width: 2.2.w
                          ),
                          boxShadow: isActive ? [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: Offset(0, 3)
                            )
                          ] : [],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isActive ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded,
                              color: isActive ? Colors.white : AppColors.primary.withOpacity(0.7),
                              size: 22.sp,
                            ),
                            SizedBox(width: 15.w),
                            Expanded(
                              child: Text(
                                conv['title'] ?? 'New Chat',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isActive ? Colors.white : AppColors.textDark,
                                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 15.sp,
                                  letterSpacing: 0.1
                                ),
                              ),
                            ),
                            if (isActive)
                              Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 14.sp)
                            else
                              GestureDetector(
                                onTap: () => _confirmDeleteChat(conv['id']),
                                child: Icon(Icons.delete_outline_rounded, color: Colors.red.withOpacity(0.6), size: 18.sp),
                              )
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteChat(String conversationId) {
     Get.defaultDialog(
      title: "Delete Chat",
      titlePadding: EdgeInsets.only(top: 25.h, bottom: 10.h),
      contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 15.h),
      backgroundColor: baseColor,
      titleStyle: Theme.of(Get.context!).textTheme.titleLarge?.copyWith(color: Colors.redAccent, fontWeight: FontWeight.bold),
      middleText: "Are you sure you want to delete this conversation? This cannot be undone.",
      middleTextStyle: Theme.of(Get.context!).textTheme.bodyMedium,
      textConfirm: "Delete",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      cancelTextColor: AppColors.primary,
      buttonColor: Colors.redAccent,
      onConfirm: () {
        chatController.deleteConversation(conversationId);
        Get.back();
      },
      radius: 20.r,
    );
  }

  void _confirmClearHistory() {
    Get.defaultDialog(
      title: "Clear All History",
      titlePadding: EdgeInsets.only(top: 25.h, bottom: 10.h),
      contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 15.h),
      backgroundColor: baseColor,
      titleStyle: Theme.of(Get.context!).textTheme.titleLarge?.copyWith(color: Colors.redAccent, fontWeight: FontWeight.bold),
      middleText: "This will permanently delete ALL your interactions. Are you sure?",
      middleTextStyle: Theme.of(Get.context!).textTheme.bodyMedium,
      textConfirm: "Delete All",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      cancelTextColor: AppColors.primary,
      buttonColor: Colors.redAccent,
      onConfirm: () {
        chatController.deleteAllConversations();
        Get.back();
      },
      radius: 20.r,
    );
  }
}
