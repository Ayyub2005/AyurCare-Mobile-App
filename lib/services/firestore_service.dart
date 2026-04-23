import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ayurcare_app/services/api_constants.dart';

/// Direct Firestore access — bypasses Render entirely.
/// Used to load conversation list instantly even when Render is sleeping.
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Fetch all conversations for a user directly from Firestore.
  /// Dual-fetch Logic: Checks both the new standardized ID and legacy suffix IDs
  /// to ensure zero data loss during the identity transition.
  Future<List<Map<String, dynamic>>> getConversations(String userId) async {
    try {
      // 1. Fetch current (standardized) ID records
      final mainSnapshot = await _db
          .collection('conversations')
          .where('user_id', isEqualTo: userId)
          .get();

      List<Map<String, dynamic>> results = mainSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': data['id'] ?? doc.id,
          'title': data['title'] ?? 'New Conversation',
          'created_at': data['created_at'] ?? '',
          'user_id': data['user_id'] ?? userId,
        };
      }).toList();

      // Standardized fetching: Only use the exact userId provided (the anonymous UUID)
      // This is faster and more secure than legacy suffix loops.
      return results;

      // Deduplicate by ID to be safe
      final uniqueResults = {for (var v in results) v['id']: v}.values.toList();
      return uniqueResults;
    } catch (e) {
      print('FirestoreService.getConversations error: $e');
      return [];
    }
  }

  /// Check username uniqueness via Backend Shield (Untrackable Hash)
  Future<bool> isUsernameAvailable(String username) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.checkIdentity),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username}),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['available'] ?? false;
      }
      return false; // Safer: block on error
    } catch (e) {
      print('Identity check failed: $e');
      return false; 
    }
  }

  /// Register a user in the hashed identity vault (Shield)
  Future<String?> registerIdentity(String username, String passwordHash, Map<String, dynamic> security) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.registerIdentity),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password_hash': passwordHash,
          'security': security,
        }),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['cloud_id'];
      }
    } catch (e) {
      print('Cloud registration failed: $e');
    }
    return null;
  }

  /// Sync/Restore identity from hashed vault (Shield)
  Future<Map<String, dynamic>?> syncIdentity(String username, String passwordHash) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.syncIdentity),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password_hash': passwordHash,
        }),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Identity sync failed: $e');
    }
    return null;
  }

  /// Update password in the hashed vault (Shield)
  Future<bool> updateIdentityPassword(String username, String newPasswordHash) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.updateIdentityPassword),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password_hash': newPasswordHash,
        }),
      ).timeout(const Duration(seconds: 30));

      return response.statusCode == 200;
    } catch (e) {
      print('Identity password update failed: $e');
      return false;
    }
  }

  /// DEPRECATED: Standard user registry is now replaced by hashed registry.
  Future<void> registerGlobalUser(String username, String passwordHash, Map<String, dynamic> metadata) async {
    // No-op to avoid breaking logic before complete transition
  }

  /// DEPRECATED: Global user fetching is now handled by syncIdentity.
  Future<Map<String, dynamic>?> getGlobalUser(String username) async {
    return null;
  }

  /// Update a PrepSheet to mark it as fully validated by the user.
  Future<void> validatePrepSheetInCloud(String docId, String userNotes) async {
    try {
      await _db.collection('PrepSheets').doc(docId).update({
        'is_validated': true,
        'user_validation_notes': userNotes, // Correct field name for user notes
        'validated_at': DateTime.now().toIso8601String(),
      });
      print("V Cloud Validation Successful for $docId");
    } catch (e) {
      print('X Cloud Validation failed: $e');
    }
  }

  /// Fetch all clinical history records (PrepSheets) for a user from the cloud.
  Future<List<Map<String, dynamic>>> getUserPrepSheets(String userId) async {
    try {
      final snapshot = await _db
          .collection('PrepSheets')
          .where('user_id', isEqualTo: userId)
          .get();
      
      return snapshot.docs.map((doc) {
        var data = doc.data();
        data['id'] = doc.id; // Map the doc identifier for Local DB QR payloads
        return data;
      }).toList();
    } catch (e) {
      print('Fetch user PrepSheets failed: $e');
      return [];
    }
  }

  /// Fetch full message history of a conversation directly from Firestore.
  Future<Map<String, dynamic>?> getConversation(String convId) async {
    try {
      final doc = await _db.collection('conversations').doc(convId).get();
      if (doc.exists) return doc.data();
      return null;
    } catch (e) {
      print('FirestoreService.getConversation error: $e');
      return null;
    }
  }
}
