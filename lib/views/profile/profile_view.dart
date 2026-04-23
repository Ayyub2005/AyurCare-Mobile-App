import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/profile_controller.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/utils/responsive.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../widgets/neumorphic_container.dart';
import 'dosha_quiz_view.dart';

class ProfileView extends StatelessWidget {
  ProfileView({Key? key}) : super(key: key);
  
  final ProfileController _controller = Get.put(ProfileController());
  final AuthController _auth = Get.find<AuthController>();
  final Color baseColor = AppColors.base;

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double maxWidth = screenWidth > 900 ? 800 : screenWidth * 0.95;

    return WillPopScope(
      onWillPop: () async {
        if (_controller.hasChanges) {
           bool? shouldLeave = await Get.defaultDialog<bool>(
             title: "Unsaved Changes",
             middleText: "You have unsaved changes. Do you want to save them before leaving?",
             backgroundColor: baseColor,
             actions: [
                Padding(
                   padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 10.h),
                   child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(result: false),
                          child: Text("Cancel", style: TextStyle(color: Colors.grey)),
                        ),
                        SizedBox(width: 8.w),
                        TextButton(
                          onPressed: () {
                             _controller.resetProfile();
                             Get.back(result: true);
                          },
                          child: Text("Discard", style: TextStyle(color: Colors.redAccent)),
                        ),
                        SizedBox(width: 8.w),
                        TextButton(
                          onPressed: () async {
                             bool success = await _controller.saveProfile(showSnackbar: false);
                             if (success) {
                               Get.back(result: true);
                             }
                          }, 
                          child: Text("Save", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ),
                      ],
                   ),
                )
             ]
           );
           return shouldLeave ?? false;
        }
        return true;
      },
      child: Scaffold(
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
                          "Profile",
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22.sp,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      _buildAppBarBtn(
                        icon: Icons.logout_rounded,
                        onTap: () => _confirmLogout(context),
                        tooltip: "Logout",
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
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              children: [
                SizedBox(height: 15.h),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: Responsive.sidePadding(), vertical: 10.h),
                    child: Column(
                      children: [
                        _buildSectionCard("Constitution & Identity", Icons.person_outline, _buildPersonalSection()),
                        SizedBox(height: 25.h),
                        _buildSectionCard("Lifestyle & Habits", Icons.wb_sunny_outlined, _buildLifestyleSection()),
                        SizedBox(height: 25.h),
                        _buildSectionCard("Medical Profile", Icons.medical_services_outlined, _buildMedicalSection()),
                        SizedBox(height: 30.h),
                        _saveButton(),
                        SizedBox(height: 30.h),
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

  Widget _buildSectionCard(String title, IconData icon, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, bottom: 15.h),
          child: Row(
            children: [
              Icon(icon, size: 18.sp, color: AppColors.primary),
              SizedBox(width: 8.w),
              Text(title, style: Theme.of(Get.context!).textTheme.titleLarge?.copyWith(fontSize: 18.sp)),
            ],
          ),
        ),
        NeumorphicContainer(
          borderRadius: 20.r,
          backgroundColor: AppColors.creamSurface,
          padding: EdgeInsets.all(20.w),
          child: content,
        ),
      ],
    );
  }

  // Section Content Builders
  Widget _buildPersonalSection() {
    return Column(
      children: [
         Obx(() => _buildNeuDropdown(
           "Age Range", 
           _controller.selectedAgeRange.value, 
           ["18-25", "26-35", "36-45", "46-55", "56-65", "65+"],
           (val) => _controller.selectedAgeRange.value = val
         )),
         SizedBox(height: 10.h),
         Obx(() => _buildNeuDropdown(
           "Gender",
           _controller.selectedGender.value,
           ["Male", "Female"],
           (val) => _controller.selectedGender.value = val
         )),
         SizedBox(height: 10.h),
         Row(
           crossAxisAlignment: CrossAxisAlignment.end,
           children: [
             Expanded(child: _buildNeuInput(_controller.dosha, "Dosha Type", Icons.grass)),
             SizedBox(width: 15.w),
             GestureDetector(
               onTap: () => Get.to(() => DoshaQuizView()),
               child: Column(
                 children: [
                   Text("Quiz", style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
                   SizedBox(height: 5.h),
                   NeumorphicContainer(
                     width: 45.w, height: 45.w, 
                     borderRadius: 12.w,
                     child: Icon(Icons.quiz, color: AppColors.primary, size: 20.sp),
                   ),
                 ],
               ),
             )
           ],
         ),
      ],
    );
  }

  Widget _buildLifestyleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         Obx(() => _buildNeuDropdown(
           "Diet", 
           _controller.selectedDiet.value, 
           ["Vegetarian", "Vegan", "Non-Vegetarian", "Eggetarian"],
           (val) => _controller.selectedDiet.value = val
         )),
         SizedBox(height: 20.h),
         Obx(() => _buildNeuDropdown(
           "Sleep", 
           _controller.selectedSleep.value, 
           ["< 6 Hours", "6-8 Hours", "> 8 Hours", "Irregular"],
           (val) => _controller.selectedSleep.value = val
         )),
         SizedBox(height: 20.h),
         Obx(() => _buildNeuDropdown(
           "Exercise", 
           _controller.selectedExercise.value, 
           ["Sedentary", "Light (1-2 days/wk)", "Moderate (3-5 days/wk)", "Active (Daily)"],
           (val) => _controller.selectedExercise.value = val
         )),
         SizedBox(height: 25.h),
         Text("Habits", style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
         SizedBox(height: 12.h),
         Obx(() => Wrap(
           spacing: 8.w, runSpacing: 8.h,
           children: ["Smoking", "Alcohol", "Caffeine", "Tobacco"].map((habit) {
             bool isSelected = _controller.selectedAddictions.contains(habit);
             return GestureDetector(
               onTap: () => _controller.toggleAddiction(habit),
               child: NeumorphicContainer(
                 padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                 borderRadius: 20.w,
                 backgroundColor: isSelected ? AppColors.primary : AppColors.base.withOpacity(0.5),
                 showBorder: !isSelected,
                 isPressed: isSelected, 
                 child: Text(
                   habit, 
                   style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(
                     color: isSelected ? Colors.white : AppColors.textLight, 
                     fontWeight: FontWeight.bold,
                     fontSize: 14.sp
                   )
                 ),
               ),
             );
           }).toList(),
         )),
      ],
    );
  }

  Widget _buildMedicalSection() {
    return Column(
      children: [
         _buildChipInput("Allergies", _controller.allergyList, Icons.warning_amber_rounded, "allergy"),
         SizedBox(height: 20.h),
         _buildChipInput("Conditions", _controller.conditionList, Icons.healing, "condition"),
         SizedBox(height: 20.h),
         _buildChipInput("History", _controller.medicalHistoryList, Icons.history, "history"),
         SizedBox(height: 10.h),
         _buildMedicationSection(),
      ],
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

  
  // -- Reuseable Components --



  Widget _saveButton() {
    return Center(
      child: GestureDetector(
        onTap: _controller.saveProfile,
        child: NeumorphicContainer(
          padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 50.w),
          borderRadius: 30.w,
          backgroundColor: AppColors.primary,
          showBorder: false,
          child: Text("SAVE CHANGES", style: Theme.of(Get.context!).textTheme.labelLarge?.copyWith(fontSize: 15.sp)),
        ),
      ),
    );
  }

  Widget _buildMedicationSection() {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final durationCtrl = TextEditingController();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Text("Current Medications", style: Theme.of(Get.context!).textTheme.titleMedium?.copyWith(fontSize: 17.sp)),
        ),
        SizedBox(height: 10.h),
        // Add Form
        Column(
          children: [
            _buildSimpleNeuInput(nameCtrl, "Medication Name", Icons.medication),
            SizedBox(height: 10.h),
            Row(
              children: [
                 Expanded(child: _buildSimpleNeuInput(doseCtrl, "Dose", Icons.monitor_weight)),
                 SizedBox(width: 10.w),
                 Expanded(child: _buildSimpleNeuInput(durationCtrl, "Duration", Icons.timer)),
              ],
            ),
            SizedBox(height: 15.h),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () {
                   _controller.addMedication(nameCtrl.text, doseCtrl.text, durationCtrl.text);
                   nameCtrl.clear(); doseCtrl.clear(); durationCtrl.clear();
                },
                child: NeumorphicContainer(
                  padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                  borderRadius: 20.w,
                  backgroundColor: AppColors.primary,
                  showBorder: false,
                  child: Text("ADD", style: Theme.of(Get.context!).textTheme.labelLarge!.copyWith(fontSize: 15.sp)),
                ),
              ),
            )
          ],
        ),
        SizedBox(height: 20.h),
        // Data Table
        Obx(() {
          if (_controller.medicationList.isEmpty) return SizedBox.shrink();
          return NeumorphicContainer(
            padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 5.w),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20.w,
                headingTextStyle: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                columns: [
                  DataColumn(label: Text("Name")),
                  DataColumn(label: Text("Dose")),
                  DataColumn(label: Text("Duration")),
                  DataColumn(label: Text("Action")),
                ],
                rows: _controller.medicationList.asMap().entries.map((entry) {
                   int idx = entry.key;
                   Map<String, String> med = entry.value;
                   return DataRow(cells: [
                     DataCell(Text(med['name'] ?? "")),
                     DataCell(Text(med['dose'] ?? "")),
                     DataCell(Text(med['duration'] ?? "")),
                     DataCell(
                       IconButton(
                         icon: Icon(Icons.delete, color: Colors.redAccent, size: 20.sp), 
                         onPressed: () => _controller.removeMedication(idx)
                       )
                     ),
                   ]);
                }).toList(),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSimpleNeuInput(TextEditingController ctrl, String hint, IconData icon) {
    return NeumorphicContainer(
        isPressed: true,
        borderRadius: 15.w, 
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 0),
        child: TextField(
            controller: ctrl,
            style: Theme.of(Get.context!).textTheme.bodyMedium, 
            decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(fontSize: 16.sp),
              prefixIcon: Icon(icon, color: AppColors.primary, size: 20.sp),
              prefixIconConstraints: BoxConstraints(minWidth: 40, minHeight: 0),
            ),
        ),
    );
  }

  Widget _buildChipInput(String title, RxList<String> list, IconData icon, String category) {
    final textCtrl = TextEditingController();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, bottom: 8.h),
          child: Text(title, style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold,fontSize: 15.sp)),
        ),
        Row(
          children: [
            Expanded(
              child: NeumorphicContainer(
                height: 50.h,
                isPressed: true,
                borderRadius: 15.w,
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 0),
                child: TextField(
                  controller: textCtrl,
                  style: Theme.of(Get.context!).textTheme.bodyMedium,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: "Add $title",
                    hintStyle: TextStyle(fontSize: 15.sp),
                    prefixIcon: Icon(icon, color: AppColors.primary, size: 20.sp),
                    prefixIconConstraints: BoxConstraints(minWidth: 40, minHeight: 0),
                  ),
                  onSubmitted: (val) {
                    _controller.validateAndAddItem(list, val, category);
                    textCtrl.clear();
                  },
                ),
              ),
            ),
            SizedBox(width: 10.w),
            GestureDetector(
              onTap: () {
                _controller.validateAndAddItem(list, textCtrl.text, category);
                textCtrl.clear();
              },
              child: NeumorphicContainer(
                 width: 45.w, height: 45.w, borderRadius: 12.w,
                 backgroundColor: AppColors.primary,
                 showBorder: false,
                 child: Obx(() => _controller.isValidating.value 
                     ? Padding(padding: EdgeInsets.all(12.w), child: CircularProgressIndicator(strokeWidth: 2.w, color: Colors.white)) 
                     : Icon(Icons.add, color: Colors.white, size: 20.sp)),
              ),
            )
          ],
        ),
        SizedBox(height: 10.h),
        Obx(() => Wrap(
          spacing: 8.w, runSpacing: 8.h,
          children: list.map((item) => Chip(
            label: Text(item, style: Theme.of(Get.context!).textTheme.bodyMedium),
            backgroundColor: baseColor,
            deleteIcon: Icon(Icons.close, size: 16.sp),
            onDeleted: () => _controller.removeItem(list, item),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
          )).toList(),
        )),
      ],
    );
  }

  Widget _buildNeuDropdown(String hint, String? value, List<String> items, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, bottom: 8.h),
          child: Text(hint, style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold,fontSize: 15.sp)),
        ),
        NeumorphicContainer(
          isPressed: false,
          borderRadius: 15.w,
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 5.h),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              hint: Text("Select $hint", style: Theme.of(Get.context!).inputDecorationTheme.hintStyle),
              value: items.contains(value) ? value : null,
              dropdownColor: baseColor,
              items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: Theme.of(Get.context!).textTheme.bodyMedium!.copyWith(fontSize: 15.sp)))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNeuInput(TextEditingController controller, String hint, IconData icon, {bool isNumeric = false, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, bottom: 8.h),
          child: Text(hint, style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold,fontSize: 15.sp)),
        ),
        NeumorphicContainer(
          isPressed: true,
          borderRadius: 10.w,
          height: 45.h,
          child: TextField(
            controller: controller,
            keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
            maxLines: maxLines,
            style: Theme.of(Get.context!).textTheme.bodyMedium?.copyWith(color: Colors.black87,fontSize: 15.sp),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: "Enter $hint",
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNeuIconBtn(IconData icon, VoidCallback onPressed, {String? tooltip, Color? color}) {
    return GestureDetector(
      onTap: onPressed,
      child: Tooltip(
        message: tooltip ?? "",
        child: NeumorphicContainer(
          width: 45.w,
          height: 45.w,
          borderRadius: 25.w,
          backgroundColor: baseColor,
          child: Icon(icon, color: color ?? AppColors.primary, size: 22.sp),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    Get.defaultDialog(
      title: "Logout?",
      titlePadding: EdgeInsets.only(top: 25.h, bottom: 10.h),
      contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 15.h),
      backgroundColor: AppColors.base,
      titleStyle: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
      middleText: "Are you sure you want to sign out of your Ayurvedic journey?",
      middleTextStyle: Theme.of(context).textTheme.bodyMedium,
      textConfirm: "Sign Out",
      textCancel: "Stay",
      confirmTextColor: Colors.white,
      cancelTextColor: AppColors.primary,
      buttonColor: AppColors.goldenBrown,
      onConfirm: () => _auth.logout(),
      onCancel: () {},
      radius: 20.r,
    );
  }
}
