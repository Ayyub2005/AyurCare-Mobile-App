import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/services/database_service.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/models/user_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:ayurcare_app/services/api_constants.dart';

import '../services/chat_service.dart';
import 'package:ayurcare_app/utils/app_colors.dart';

import '../services/firestore_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'dart:convert';

class ConsultationController extends GetxController {
  DatabaseService get _dbService => Get.find<DatabaseService>();
  final AuthController _authController = Get.find<AuthController>();

  var prepSheets = <Map<String, dynamic>>[].obs;
  var isLoading = false.obs;
  var pdfLoadingStates = <String, bool>{}.obs; // Track loading per QR payload

  var searchText = "".obs;
  
  // Robust Date Parser supporting both ISO and Custom Clinical Formats (YYYYMMDD_HHMMSS)
  DateTime? _parseDateTime(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return null;
    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      try {
        if (dateStr.length >= 15 && dateStr.contains('_')) {
          final parts = dateStr.split('_');
          final d = parts[0];
          final t = parts[1];
          final year = int.parse(d.substring(0, 4));
          final month = int.parse(d.substring(4, 6));
          final day = int.parse(d.substring(6, 8));
          final hour = int.parse(t.substring(0, 2));
          final minute = int.parse(t.substring(2, 4));
          return DateTime(year, month, day, hour, minute);
        }
      } catch (_) {}
    }
    return null;
  }

  // Helper to check if a record has entered the clinical lifecycle
  bool _isVerified(Map<String, dynamic> sheet) {
    return (sheet['is_verified'] == 1) || 
           (sheet['confirmed_diagnosis']?.isNotEmpty ?? false) || 
           (sheet['generated_advice']?.isNotEmpty ?? false);
  }

  // Reactive filtered list that enforces the 3-day expiry rule and clinical lifecycle gating
  List<Map<String, dynamic>> get filteredPrepSheets {
    // 1. Initial Gating & Expiry Filter
    final visibleSheets = prepSheets.where((sheet) {
      // Gate 1: Clinical Lifecycle (Must be Scanned/Verified)
      if (!_isVerified(sheet)) return false;

      // Gate 2: Expiry (3-day rule for non-validated records)
      final bool isValidated = sheet['is_validated'] == 1;
      if (!isValidated) {
        if (!isWindowOpen(sheet['created_at'] ?? "")) return false;
      }

      return true;
    }).toList();

    if (searchText.value.isEmpty) {
      return visibleSheets;
    }
    
    final query = searchText.value.toLowerCase();
    
    // 2. Search Filter
    final matched = visibleSheets.where((sheet) {
      final diagnosis = (sheet['confirmed_diagnosis'] ?? '').toString().toLowerCase();
      final advice = (sheet['generated_advice'] ?? '').toString().toLowerCase();
      return diagnosis.contains(query) || advice.contains(query);
    }).toList();
    
    // 3. Sort (Diagnosis matches on top)
    matched.sort((a, b) {
       final aMatch = (a['confirmed_diagnosis'] ?? '').toString().toLowerCase().contains(query);
       final bMatch = (b['confirmed_diagnosis'] ?? '').toString().toLowerCase().contains(query);
       if (aMatch && !bMatch) return -1;
       if (!aMatch && bMatch) return 1;
       return 0;
    });
    
    return matched;
  }
  
  final feedbackController = TextEditingController();
  
  // For selecting prescription image
  var selectedImagePaths = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    // Start background sync for clinical history restoration
    _initialLoad();
  }

  Future<void> _initialLoad() async {
    // 1. Load from local DB
    await loadPrepSheets();

    // 2. If this is a fresh install (local is empty), trigger ONE-TIME Cloud Recovery.
    // This allows history to load after reinstall, but prevents future sync-wipes.
    if (prepSheets.isEmpty) {
      print("Fresh Install detected: Local consultations empty. Triggering Cloud Recovery...");
      await syncHistoryWithCloud();
    }
  }

  Future<void> loadPrepSheets() async {
    try {
      User? user = _authController.currentUser.value;
      if (user == null) return;

      // --- 0. BACKGROUND CLEANUP ---
      // Remove consultations that are older than 3 days and were never scanned/validated
      await _dbService.deleteExpiredPrepSheets();

      // --- 1. INSTANT LOCAL LOAD ---
      // Get what we have in SQLite immediately for zero-lag UI
      var rawList = await _dbService.getPrepSheets(user.id!);
      prepSheets.assignAll(List<Map<String, dynamic>>.from(rawList));
      
      // Clinical Audit Log
      print("🔍 INSTANT LOAD: Found ${rawList.length} records in local memory.");

      // --- 2. SILENT BACKGROUND SYNC ---
      // We do NOT await this, allowing the UI to stay responsive while we poll the server.
      _syncPendingRecords(user.id!);

    } finally {
      isLoading.value = false;
    }
  }

  /// Silent background worker to update statuses without blocking the UI
  Future<void> _syncPendingRecords(int userId) async {
    var pending = await _dbService.getPendingPrepSheets(userId);
    if (pending.isEmpty) return;

    ChatService chatService = ChatService();
    for (var sheet in pending) {
      String payload = sheet['qr_payload']; 
      String convId = payload.replaceAll("AYUR-", "");
      
      try {
        // Background poll with a shorter timeout for silent work
        var serverData = await chatService.getScanData(convId).timeout(Duration(seconds: 15));
        if (serverData != null) {
            await _dbService.updatePrepSheetStatus(
              payload,
              isScanned: (serverData['is_scanned'] == true) ? 1 : 0,
              isVerified: (serverData['is_verified'] == true) ? 1 : 0,
              diagnosis: serverData['confirmed_diagnosis'],
              practitionerNotes: serverData['clinical_notes'] ?? serverData['practitioner_notes'],
              validatedAt: serverData['validated_at'],
            );
            
            // Re-fetch only once after changes
            var updatedList = await _dbService.getPrepSheets(userId);
            prepSheets.assignAll(List<Map<String, dynamic>>.from(updatedList));
        }
      } catch (e) {
        print("Background poll catch: $e");
      }
    }
  }

  /// Syncs past PrepSheets from Firestore to local SQLite.
  /// Used for restoring history after a fresh installation.
  Future<void> syncHistoryWithCloud() async {
    try {
      isLoading.value = true;
      User? user = _authController.currentUser.value;
      if (user == null) return;
      
      final FirestoreService firestoreService = FirestoreService();
      String? cloudUserId = user.cloudId;
      
      if (cloudUserId == null || cloudUserId.isEmpty) {
        print("Consultation sync: cloudId is missing. Attempting auto-recovery...");
        // Call the Shield to recover the UUID using existing credentials
        final syncData = await firestoreService.syncIdentity(user.username, user.password);
        
        if (syncData != null && syncData['success'] == true && syncData['cloud_id'] != null) {
          cloudUserId = syncData['cloud_id'];
          user.cloudId = cloudUserId;
          await _dbService.updateUser(user.toMap());
          Get.snackbar("Identity Restored", "Re-linked to your untrackable ID: $cloudUserId", 
              backgroundColor: Colors.blue.withOpacity(0.8), colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        } else {
          Get.snackbar("Sync Failure", "Could not recover your cloud identity. Please re-login.", 
              backgroundColor: Colors.red.withOpacity(0.8), colorText: Colors.white);
          return;
        }
      }
      
      List<Map<String, dynamic>> cloudSheets = await firestoreService.getUserPrepSheets(cloudUserId!);
      
      if (cloudSheets.isNotEmpty) {
        // --- 1. LOCAL DATA PRESERVATION ---
        // Fetch current local sheets to preserve 'prescription_path' (images only stored locally)
        var localSnap = await _dbService.getPrepSheets(user.id!);
        Map<String, String> localImageMap = {};
        for (var row in localSnap) {
           if (row['qr_payload'] != null && row['prescription_path'] != null) {
              localImageMap[row['qr_payload']] = row['prescription_path'];
           }
        }

        // --- 2. PRECISION UPSERT ---
        // We no longer wipe history. Instead, we layer cloud data on top.
        print("Hard Sync: Merging ${cloudSheets.length} clinical records from cloud for UUID: $cloudUserId");
        for (int i = 0; i < cloudSheets.length; i++) {
          var cs = cloudSheets[i];
          // CLOUD FIELD HARVESTING: Support multiple naming conventions 
          // (is_verified vs isVerified, boolean vs integer)
          int isScanned = (cs['is_scanned'] == true || cs['is_scanned'] == 1 || cs['isScanned'] == true) ? 1 : 0;
          int isVerified = (cs['is_verified'] == true || cs['is_verified'] == 1 || cs['isVerified'] == true) ? 1 : 0;
          int isValidated = (cs['is_validated'] == true || cs['is_validated'] == 1 || cs['isValidated'] == true) ? 1 : 0;
          
          // Legacy check: If the record was already marked as finished in old system
          if (cs['status'] == 'verified' || cs['status'] == 'validated') {
             isVerified = 1;
             if (cs['status'] == 'validated') isValidated = 1;
          }

          // ... (Rest of date logic) ...

          // Date Standardization ... (keep existing) ...
          String createdAt;
          dynamic rawDate = cs['created_at'];
          if (rawDate == null) {
            createdAt = DateTime.now().toIso8601String();
          } else if (rawDate is Timestamp) {
            createdAt = rawDate.toDate().toIso8601String();
          } else if (rawDate is String) {
            if (rawDate.contains('seconds=')) {
              try {
                final secPart = rawDate.split('seconds=')[1].split(',')[0];
                final seconds = int.parse(secPart);
                createdAt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000).toIso8601String();
              } catch (_) { createdAt = rawDate; }
            } else { createdAt = rawDate; }
          } else if (rawDate is Map && rawDate.containsKey('_seconds')) {
            createdAt = DateTime.fromMillisecondsSinceEpoch(rawDate['_seconds'] * 1000).toIso8601String();
          } else {
            createdAt = rawDate.toString();
          }

          // Identity Anchor: Generate a verifiable QR payload string
          // We prioritize the Cloud Doc ID, then the local ID, then a timestamp fallback 
          // to ensure the UNIQUE constraint in SQLite is never violated.
          String docId = cs['id'] ?? cs['doc_id'] ?? cs['documentId'] ?? "SYNC-${DateTime.now().millisecondsSinceEpoch}-$i";
          String payload = "AYUR-$docId";
          
          Map<String, dynamic> localSheet = {
            'user_id': user.id,
            'qr_payload': payload, 
            'problem_summary': cs['summary'] ?? cs['problem_summary'] ?? "",
            'generated_advice': cs['generated_advice'] ?? "",
            'is_scanned': isScanned, 
            'is_verified': isVerified,
            'is_validated': isValidated,
            'confirmed_diagnosis': cs['confirmed_diagnosis'] ?? cs['diagnosis'] ?? "",
            'practitioner_notes': cs['clinical_notes'] ?? cs['practitioner_notes'] ?? "",
            'prescription_path': localImageMap[payload] ?? "", 
            'created_at': createdAt,
            'validated_at': cs['validated_at'] ?? "",
          };
          
          // --- 3. SURGICAL UPDATE ---
          // Check if it already exists locally
          var existing = await _dbService.getPrepSheetByQrPayload(payload);
          if (existing != null) {
            // Preservation: Only update clinical milestones, avoid touching local images
            await _dbService.updatePrepSheetStatus(
              payload,
              isScanned: isScanned,
              isVerified: isVerified,
              isValidated: isValidated,
              diagnosis: cs['confirmed_diagnosis'] ?? cs['diagnosis'] ?? "",
              practitionerNotes: cs['clinical_notes'] ?? cs['practitioner_notes'] ?? "",
              validatedAt: cs['validated_at'] ?? "",
            );
          } else {
            // New record: Safe to insert fresh
            await _dbService.insertPrepSheet(localSheet);
          }
        }
        
        // --- MANDATORY REFRESH ---
        // Silent Refresh
        await loadPrepSheets();
        
        // We only show a snackbar if this was a significant restoration
        if (cloudSheets.isNotEmpty && cloudSheets.length > 5) {
          Get.snackbar("Clinical Vault Re-linked", "Verified ${cloudSheets.length} historical records.", 
              backgroundColor: AppColors.success, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        }
      } 
    } catch (e) {
      print("Silent history sync failed: $e");
    } finally {
      isLoading.value = false;
    }
  }


  Future<void> pickImage() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile>? images = await picker.pickMultiImage();
    
    if (images != null && images.isNotEmpty) {
      final allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
      List<String> validPaths = [];
      bool hasInvalid = false;

      for (var img in images) {
        String ext = img.path.split('.').last.toLowerCase();
        if (allowedExtensions.contains(ext)) {
          validPaths.add(img.path);
        } else {
          hasInvalid = true;
        }
      }

      if (hasInvalid) {
        Get.snackbar(
          "Invalid Format", 
          "Some files were ignored. Only JPG, PNG, and WEBP are supported for AI indexing.",
          backgroundColor: Colors.orange.withOpacity(0.8),
          colorText: Colors.white,
        );
      }

      selectedImagePaths.addAll(validPaths);
    }
  }

  void removeImage(int index) {
    if (index >= 0 && index < selectedImagePaths.length) {
      selectedImagePaths.removeAt(index);
    }
  }

  Future<void> submitConsultation(int id) async {
    if (selectedImagePaths.isEmpty || feedbackController.text.isEmpty) {
      Get.snackbar("Error", "Please upload at least one prescription and provide feedback");
      return;
    }

    isLoading.value = true;
    String joinedPaths = selectedImagePaths.join(',');

    try {
      final user = _authController.currentUser.value;
      if (user == null) {
        Get.snackbar("Error", "Authentication failed. Please log in again.");
        return;
      }

      // 1. Resolve current sheet to get QR Payload for server-side verification
      var snap = await _dbService.getPrepSheets(user.id!);
      var record = snap.firstWhereOrNull((s) => s['id'] == id);
      String? chatId;
      if (record != null && record['qr_payload'] != null) {
        chatId = record['qr_payload'].replaceAll("AYUR-", "");
      }

      var request = http.MultipartRequest('POST', Uri.parse(ApiConstants.submitConsultationSummary));
      request.fields['feedback'] = feedbackController.text;
      if (chatId != null) {
        request.fields['chat_id'] = chatId;
        request.fields['user_id'] = user.cloudId ?? "anonymous";
      }
      
      for (String path in selectedImagePaths) {
        request.files.add(await http.MultipartFile.fromPath('images', path));
      }
      
      // Handover Window: 90s for detailed AI Vision analysis
      var response = await request.send().timeout(Duration(seconds: 90));
      var responseBody = await response.stream.bytesToString();
      if (response.statusCode != 200) {
        String serverError = "";
        try {
          serverError = (json.decode(responseBody))['error'] ?? "Unknown Error";
        } catch (_) {
          serverError = "Server Status: ${response.statusCode}";
        }
        Get.snackbar("Sync Blocked", "AI Sync Failed: $serverError. Manual retry required.", 
            backgroundColor: Colors.red, colorText: Colors.white, duration: Duration(seconds: 5));
        return; // MANDATORY GATING: Do not proceed to local update or navigation
      } else {
        Get.snackbar("AI Synced", "Case Study generated successfully!", 
            backgroundColor: AppColors.success, colorText: Colors.white);
      }
    } catch (e) {
       print("AI Sync error: $e");
       Get.snackbar("Sync Failed", "Network Error: AI ingestion could not be verified. Please retry.",
           backgroundColor: Colors.red, colorText: Colors.white, duration: Duration(seconds: 5));
       return; // BLOCK on network failure
    }

    // --- SUCCESS PATH ONLY ---
    // Mark as validated in local DB ONLY if the server handshake was successful
    await _dbService.updatePrepSheetValidation(
      id,
      joinedPaths,
      feedbackController.text,
    );

    // Cleanup for next use
    feedbackController.clear();
    selectedImagePaths.clear();
    isLoading.value = false;

    await loadPrepSheets(); // Refresh list
    Get.offNamedUntil('/consultation', (route) => route.settings.name == '/home'); // Back to main list
  }

  // Helper to check if within 3 days (Validation Logic)
  bool isWindowOpen(String createdAtStr) {
    DateTime? createdAt = _parseDateTime(createdAtStr);
    if (createdAt == null) return true; // Default to open if parsing fails
    Duration diff = DateTime.now().difference(createdAt);
    return diff.inDays <= 3;
  }

  /// Downloads and opens the official AI PrepSheet PDF
  Future<void> viewPrepSheetPdf(String qrPayload) async {
    try {
      pdfLoadingStates[qrPayload] = true;
      String convId = qrPayload.replaceAll("AYUR-", "");
      
      // Download the PDF from the backend
      // Using exclude_qr=true to prioritize clinical content on mobile screens
      final url = "${ApiConstants.baseUrl}/generate_prepsheet/$convId?exclude_qr=true";
      print("Downloading PDF from: $url");
      
      final response = await http.get(Uri.parse(url)).timeout(Duration(seconds: 60));
      
      if (response.statusCode == 200) {
        final directory = await getTemporaryDirectory();
        final path = "${directory.path}/PrepSheet_$convId.pdf";
        final file = File(path);
        await file.writeAsBytes(response.bodyBytes);
        
        await OpenFile.open(path);
      } else {
         Get.snackbar("Error", "Could not generate clinical dossier. Server might be busy.",
            backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      print("PDF open error: $e");
      Get.snackbar("Error", "Failed to open PDF: $e",
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      pdfLoadingStates.remove(qrPayload);
    }
  }
}
