import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/services/database_service.dart';
import 'package:ayurcare_app/services/chat_service.dart';
import 'package:ayurcare_app/models/user_model.dart';
import 'dart:convert';

class ProfileController extends GetxController {
  final AuthController _authController = Get.find<AuthController>();
  DatabaseService get _dbService => Get.find<DatabaseService>();
  final ChatService _chatService = ChatService();
  
  // Observables for Form
  var allergyList = <String>[].obs;
  var conditionList = <String>[].obs;
  var medicalHistoryList = <String>[].obs;
  
  // Medications are now structured: {name: "...", dose: "...", duration: "..."}
  var medicationList = <Map<String, String>>[].obs;
  
  final dosha = TextEditingController();

  // Loaders
  var isValidating = false.obs; // For UI loading state
  
  // Tab State for Profile View
  var selectedTab = 0.obs;
  void changeTab(int index) => selectedTab.value = index;

  // New Dropdown/Chip Values
  var selectedAgeRange = Rxn<String>();
  var selectedDiet = Rxn<String>();
  var selectedSleep = Rxn<String>(); 
  var selectedExercise = Rxn<String>();
  
  var selectedAddictions = <String>[].obs;
  var selectedGender = Rxn<String>();

  @override
  void onInit() {
    super.onInit();
    resetProfile();
  }

  void resetProfile() {
    User? user = _authController.currentUser.value;
    if (user != null) {
      dosha.text = user.dosha ?? '';
      
      if (user.allergies?.isNotEmpty ?? false) allergyList.assignAll(user.allergies!.split(','));
      else allergyList.clear();

      if (user.medicalConditions?.isNotEmpty ?? false) conditionList.assignAll(user.medicalConditions!.split(','));
      else conditionList.clear();
      
      if (user.medicalHistory?.isNotEmpty ?? false) medicalHistoryList.assignAll(user.medicalHistory!.split(','));
      else medicalHistoryList.clear();
      
      // Load Medications (JSON List)
      if (user.currentMedications?.isNotEmpty ?? false) {
        try {
          List<dynamic> decoded = jsonDecode(user.currentMedications!);
          medicationList.assignAll(decoded.map((e) => Map<String, String>.from(e)).toList());
        } catch (e) {
          print("Medication parse error: $e");
          medicationList.clear();
        }
      } else {
        medicationList.clear();
      }
      
      selectedAgeRange.value = user.ageRange;
      selectedDiet.value = user.diet;
      selectedSleep.value = user.sleepQuality;
      selectedExercise.value = user.exerciseFrequency;
      
      if (user.addictions != null && user.addictions!.isNotEmpty) {
        selectedAddictions.assignAll(user.addictions!.split(','));
      } else {
        selectedAddictions.clear();
      }
      
      selectedGender.value = user.gender;
    }
  }
  
  void toggleAddiction(String habit) {
    if (selectedAddictions.contains(habit)) {
      selectedAddictions.remove(habit);
    } else {
      selectedAddictions.add(habit);
    }
  }
  
  // Validate and Add Item (for Allergies/Conditions)
  Future<void> validateAndAddItem(RxList<String> list, String item, String category) async {
    if (item.trim().isEmpty) return;
    if (list.contains(item.trim())) {
      Get.snackbar("Info", "$item is already added.");
      return;
    }
    
    isValidating.value = true;
    try {
      var result = await _chatService.validateMedicalTerm(item, category);
      
      // Strict Validation Check
      if (result['is_valid'] != true) {
         Get.snackbar("Invalid Input", result['message'] ?? "This term doesn't look right.", 
            backgroundColor: Colors.redAccent.withOpacity(0.8), colorText: Colors.white, duration: Duration(seconds: 4));
         return; 
      }

      String corrected = result['corrected'] ?? item;
      
      if (!list.contains(corrected)) {
         list.add(corrected);
         if (corrected != item) {
           Get.snackbar("Corrected", "Added '${corrected}' (corrected from '$item')");
         }
      } else {
        Get.snackbar("Info", "$corrected is already in your list.");
      }
    } finally {
      isValidating.value = false;
    }
  }
  
  // Add Medication Row
  void addMedication(String name, String dose, String duration) async {
    if (name.trim().isEmpty || dose.trim().isEmpty) {
      Get.snackbar("Required", "Please enter both Name and Dose.");
      return;
    }
    
    isValidating.value = true;
    try {
       // Validate Name + Dose Combination
       String fullTerm = "$name $dose";
       var result = await _chatService.validateMedicalTerm(fullTerm, 'medication');
       
       if (result['is_valid'] != true) {
         Get.snackbar("Invalid Medication", result['message'] ?? "This medication or dosage seems incorrect.", 
            backgroundColor: Colors.redAccent.withOpacity(0.8), colorText: Colors.white, duration: Duration(seconds: 4));
         return; 
       }

       // We might get a corrected string back "Metformin 500mg".
       // For UI separation, we stick to user's split if valid, or try to use corrected if simple.
       // Here we mainly trust the "is_valid" check.
       String correctedName = result['corrected'] ?? name;
       
       medicationList.add({
         'name': name.trim(), // Keep user input if validated true, or could parse correctedName
         'dose': dose.trim(),
         'duration': duration.trim()
       });
       
       Get.snackbar("Success", "Medication verified and added.");
       
    } finally {
      isValidating.value = false;
    }
  }
  
  void removeMedication(int index) {
    medicationList.removeAt(index);
  }
  
  void removeItem(RxList<String> list, String item) {
    list.remove(item);
  }

  // Check for Unsaved Changes
  bool get hasChanges {
    User? user = _authController.currentUser.value;
    if (user == null) return false;

    // Compare simple fields
    if (selectedAgeRange.value != user.ageRange) return true;
    if (selectedGender.value != user.gender) return true;
    if (selectedDiet.value != user.diet) return true;
    if (selectedSleep.value != user.sleepQuality) return true;
    if (selectedExercise.value != user.exerciseFrequency) return true;
    if (dosha.text.trim() != (user.dosha ?? '')) return true;

    // Compare Lists (Order insensitive mostly, but for simplicity Set equality)
    // Allergies
    Set<String> currentAllergies = allergyList.toSet();
    Set<String> originalAllergies = (user.allergies?.split(',') ?? []).where((s) => s.isNotEmpty).toSet();
    if (currentAllergies.length != originalAllergies.length || !currentAllergies.containsAll(originalAllergies)) return true;

    // Conditions
    Set<String> currentConditions = conditionList.toSet();
    Set<String> originalConditions = (user.medicalConditions?.split(',') ?? []).where((s) => s.isNotEmpty).toSet();
    if (currentConditions.length != originalConditions.length || !currentConditions.containsAll(originalConditions)) return true;

    // Medical History
    Set<String> currentHistory = medicalHistoryList.toSet();
    Set<String> originalHistory = (user.medicalHistory?.split(',') ?? []).where((s) => s.isNotEmpty).toSet();
    if (currentHistory.length != originalHistory.length || !currentHistory.containsAll(originalHistory)) return true;

    // Addictions
    Set<String> currentAddictions = selectedAddictions.toSet();
    Set<String> originalAddictions = (user.addictions?.split(',') ?? []).where((s) => s.isNotEmpty).toSet();
    if (currentAddictions.length != originalAddictions.length || !currentAddictions.containsAll(originalAddictions)) return true;

    // Medications
    // For medications, we compare the JSON string representation or length+content
    String currentMedsJson = jsonEncode(medicationList);
    String? originalMedsJson = user.currentMedications;
    
    // Normalize empty lists
    if (currentMedsJson == "[]" && (originalMedsJson == null || originalMedsJson.isEmpty || originalMedsJson == "[]")) {
       // Both empty, no change
    } else if (currentMedsJson != (originalMedsJson ?? "[]")) {
       return true;
    }

    return false;
  }

  Future<bool> saveProfile({bool showSnackbar = true}) async {
    User? user = _authController.currentUser.value;
    if (user == null) return false;
    
    try {
      Map<String, dynamic> updates = {
        'age_range': selectedAgeRange.value,
        'gender': selectedGender.value,
        'allergies': allergyList.join(','),
        'medical_conditions': conditionList.join(','),
        'current_medications': jsonEncode(medicationList),
        'medical_history': medicalHistoryList.join(','),
        'dosha': dosha.text.trim(),
        'diet': selectedDiet.value,
        'sleep_quality': selectedSleep.value,
        'exercise_frequency': selectedExercise.value,
        'addictions': selectedAddictions.join(','),
      };

      await _dbService.updateUserProfile(user.id!, updates);
      
      // Update local user state
      var updatedUserMap = await _dbService.getUserById(user.id!);
      if (updatedUserMap != null) {
        _authController.currentUser.value = User.fromMap(updatedUserMap);
      }
      
      if (showSnackbar) {
        Get.snackbar("Success", "Profile updated successfully");
      }
      return true;
    } catch (e) {
      print(e);
      if (showSnackbar) {
        Get.snackbar("Error", "Failed to update profile");
      }
      return false;
    }
  }
}
