import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/models/user_model.dart';
import 'package:ayurcare_app/services/database_service.dart';
import 'package:ayurcare_app/services/firestore_service.dart';

import 'package:shared_preferences/shared_preferences.dart';

class AuthController extends GetxController {
  DatabaseService get _dbService => Get.find<DatabaseService>();
  
  var currentUser = Rxn<User>();
  var isLoggedIn = false.obs;
  var isLoading = false.obs; // Added missing loader

  String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    return md5.convert(bytes).toString(); // Switched to MD5 per user request
  }

  // Called from SplashView
  Future<void> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey('current_user')) {
      final username = prefs.getString('current_user')!;
      final userData = await _dbService.getUser(username);
      
      if (userData != null) {
        currentUser.value = User.fromMap(userData);
        isLoggedIn.value = true;
        Get.offAllNamed('/home');
        return;
      }
    }
    // No user or invalid user
    Get.offAllNamed('/login');
  }

  // Updated Register Signature
  Future<void> register(String username, String password, String confirmPassword, 
      String q1, String a1, String q2, String a2, String q3, String a3, {String gender = ''}) async {
    
    if (username.isEmpty || password.isEmpty || confirmPassword.isEmpty || 
        q1.isEmpty || a1.isEmpty || q2.isEmpty || a2.isEmpty || q3.isEmpty || a3.isEmpty) {
      Get.snackbar("Error", "Please fill all fields");
      return;
    }

    if (password != confirmPassword) {
      Get.snackbar("Error", "Passwords do not match");
      return;
    }

    isLoading.value = true;
    try {
      final String normalizedUsername = username.trim().toLowerCase();
      final FirestoreService firestoreService = FirestoreService();

      // 1. Check if username exists LOCALLY
      var existingLocal = await _dbService.getUser(normalizedUsername);
      if (existingLocal != null) {
        Get.snackbar("Error", "Username already exists on this device");
        return;
      }

      // 2. Check if username exists GLOBALLY (Pre-flight check)
      bool isAvailable = await firestoreService.isUsernameAvailable(normalizedUsername);
      if (!isAvailable) {
        Get.snackbar("Error", "Username is already taken globally",
            backgroundColor: Get.theme.colorScheme.error, colorText: Get.theme.colorScheme.onError);
        return;
      }

      // 3. Create User record
      User newUser = User(
        username: normalizedUsername,
        password: _hashPassword(password),
        securityQuestion1: q1,
        securityAnswer1: a1,
        securityQuestion2: q2,
        securityAnswer2: a2,
        securityQuestion3: q3,
        securityAnswer3: a3,
        ageRange: "",
        gender: gender.isNotEmpty ? gender : null,
      );
      
      int id = await _dbService.insertUser(newUser.toMap());
      newUser.id = id;
      
      // 4. Register GLOBALLY in Hashed Identity Shield (Untrackable)
      String? cloudId = await firestoreService.registerIdentity(
        normalizedUsername, 
        newUser.password, 
        {
          'q1': q1, 'a1': a1,
          'q2': q2, 'a2': a2,
          'q3': q3, 'a3': a3,
        }
      );

      if (cloudId == null) {
        throw Exception("Identity registration failed");
      }

      newUser.cloudId = cloudId;
      await _dbService.updateUser(newUser.toMap());
      
      // Auto-login after registration
      currentUser.value = newUser;
      isLoggedIn.value = true;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('current_user', normalizedUsername);
      
      Get.snackbar("Success", "Account created successfully!");
      
      // Navigate to Home (RootView) with Profile tab (index 2) selected
      Get.offAllNamed('/home', arguments: {'index': 2});
    } catch (e) {
      print(e);
      Get.snackbar("Error", "Registration failed");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> login(String username, String password) async {
    final String normalizedUsername = username.trim().toLowerCase();
    isLoading.value = true;
    try {
      final FirestoreService firestoreService = FirestoreService();
      String hashedInput = _hashPassword(password);

      // 1. Check local SQLite
      var userData = await _dbService.getUser(normalizedUsername);
      
      if (userData == null) {
        // 2. Fresh installation? Check Cloud Shield for recovery
        print("User not found locally, checking Cloud Shield...");
        final syncData = await firestoreService.syncIdentity(normalizedUsername, hashedInput);
        
        if (syncData != null && syncData['success'] == true) {
          // Re-hydrate local database with Secret UUID and Security Questions
          final security = syncData['security'] ?? {};
          final cloudId = syncData['cloud_id'];
          // Fetch and merge profile data if returned from Cloud Shield
          final profile = syncData['profile'] ?? {};
          
          User recoveredUser = User(
            username: normalizedUsername,
            password: hashedInput,
            cloudId: cloudId,
            securityQuestion1: security['q1'] ?? "",
            securityAnswer1: security['a1'] ?? "",
            securityQuestion2: security['q2'] ?? "",
            securityAnswer2: security['a2'] ?? "",
            securityQuestion3: security['q3'] ?? "",
            securityAnswer3: security['a3'] ?? "",
            
            // Re-hydrate clinical profile
            ageRange: profile['age_range'] ?? "",
            gender: profile['gender'] ?? "",
            allergies: profile['allergies'] ?? "",
            medicalConditions: profile['medical_conditions'] ?? "",
            currentMedications: profile['current_medications'] ?? "",
            medicalHistory: profile['medical_history'] ?? "",
            dosha: profile['dosha'] ?? "",
            diet: profile['diet'] ?? "",
            sleepQuality: profile['sleep_quality'] ?? "",
            exerciseFrequency: profile['exercise_frequency'] ?? "",
            addictions: profile['addictions'] ?? "",
          );
          
          int newLocalId = await _dbService.insertUser(recoveredUser.toMap());
          recoveredUser.id = newLocalId;
          userData = recoveredUser.toMap();
          
          Get.snackbar("Syncing", "Anonymous account recovered safely. History is being restored.",
              backgroundColor: Get.theme.colorScheme.primary.withOpacity(0.7), colorText: Colors.white);
        }
      }

      if (userData != null) {
        // If user exists locally but has no cloud_id yet, fetch it from Shield
        if (userData['cloud_id'] == null || userData['cloud_id'].toString().isEmpty) {
          print("User found locally but missing cloud_id. Fetching from Shield...");
          final syncData = await firestoreService.syncIdentity(normalizedUsername, hashedInput);
          if (syncData != null && syncData['success'] == true) {
            userData = Map<String, dynamic>.from(userData);
            userData['cloud_id'] = syncData['cloud_id'];
            await _dbService.updateUser(userData);
            print("cloud_id restored: ${syncData['cloud_id']}");
          }
        }

        if (userData['password'] == hashedInput) {
          currentUser.value = User.fromMap(userData);
          isLoggedIn.value = true;
          
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('current_user', normalizedUsername);
          
          Get.offAllNamed('/home');
          return;
        }
      }
      Get.snackbar("Error", "Invalid credentials");
    } catch (e) {
      print(e);
      Get.snackbar("Error", "Login failed");
    } finally {
      isLoading.value = false;
    }
  }

  void logout() async {
    currentUser.value = null;
    isLoggedIn.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('current_user');
    Get.offAllNamed('/login'); 
  }

  /// Direct check for UI stepped navigation
  Future<bool> checkUsernameAvailability(String username) async {
    if (username.isEmpty) return false;
    final FirestoreService fs = FirestoreService();
    return await fs.isUsernameAvailable(username.trim().toLowerCase());
  }

  Future<User?> getUserForReset(String username) async {
    var userData = await _dbService.getUser(username.trim().toLowerCase());
    if (userData != null) {
      return User.fromMap(userData);
    }
    return null;
  }

  Future<bool> resetPassword(String username, String newPassword) async {
    try {
      final String normalizedUsername = username.trim().toLowerCase();
      String hashedPassword = _hashPassword(newPassword);
      
      // 1. Update LOCAL
      await _dbService.updateUserPassword(normalizedUsername, hashedPassword);
      
      // 2. Update CLOUD SHIELD
      final FirestoreService firestoreService = FirestoreService();
      bool cloudSuccess = await firestoreService.updateIdentityPassword(normalizedUsername, hashedPassword);
      
      if (!cloudSuccess) {
         print("Warning: Cloud password sync failed. Recovery might use old password.");
      }
      
      return true;
    } catch (e) {
      print(e);
      Get.snackbar("Error", "Password reset failed");
      return false;
    }
  }
}
