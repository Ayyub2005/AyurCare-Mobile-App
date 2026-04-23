import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:ayurcare_app/services/api_constants.dart';
import 'package:ayurcare_app/models/chat_model.dart';
import 'package:path_provider/path_provider.dart';

class ChatService {
  
  // Singleton
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  /// Start a new conversation
  Future<String?> startNewConversation(String userId) async {
    try {
      var response = await http.post(
        Uri.parse(ApiConstants.newConversation),
        body: {'user_id': userId}
      ).timeout(Duration(seconds: 5));
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data['conversation_id'];
      }
    } catch (e) {
      print("Error starting conversation: $e");
    }
    return null;
  }

  /// Get list of all conversations
  Future<List<Map<String, dynamic>>> getConversations(String userId) async {
    try {
      var url = Uri.parse(ApiConstants.getConversations).replace(queryParameters: {'user_id': userId});
      // Timeout is 45s to allow Render cold start (~30s) to complete
      var response = await http.get(url).timeout(Duration(seconds: 45));
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      }
    } catch (e) {
      print("Error fetching conversations: $e");
    }
    return [];
  }

  /// Get specific conversation history/messages
  Future<Map<String, dynamic>?> getConversation(String convId) async {
     try {
      var response = await http.get(Uri.parse("${ApiConstants.getConversation}/$convId"))
          .timeout(Duration(seconds: 45));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print("Error fetching conversation: $e");
    }
    return null;
  }

  /// Send message and get AI response
  Future<Map<String, dynamic>?> sendMessage(String msg, String convId, String userId, {Map<String, dynamic>? userProfile, String historyJson = '[]'}) async {
    try {
      var response = await http.post(
        Uri.parse(ApiConstants.sendMessage),
        body: {
          'msg': msg,
          'conversation_id': convId,
          'user_id': userId,
          'history': historyJson,
          if (userProfile != null) 'user_profile': jsonEncode(userProfile), 
        }
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print("Error sending message: $e");
    }
    return null;
  }

  /// Ping the server to wake it up (since it's hosted on Render free tier)
  Future<bool> pingServer() async {
    try {
      var response = await http.get(Uri.parse(ApiConstants.baseUrl)).timeout(Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      print("Error pinging server: $e");
      return false;
    }
  }

  /// Delete a conversation
  Future<bool> deleteConversation(String convId) async {
     try {
      var response = await http.post(
        Uri.parse(ApiConstants.deleteConversation),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({'conversation_id': convId})
      );
      if (response.statusCode == 200) {
        return true;
      }
    } catch (e) {
      print("Error deleting conversation: $e");
    }
    return false;
  }

  /// Delete all conversations
  Future<bool> deleteAllConversations(String userId) async {
     try {
      var url = Uri.parse(ApiConstants.deleteAllConversations);
      var response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({'user_id': userId})
      );
      if (response.statusCode == 200) {
        return true;
      }
    } catch (e) {
      print("Error deleting all conversations: $e");
    }
    return false;
  }

  /// Check if a conversation has been marked as scanned on the server
  Future<bool> isConversationScanned(String convId) async {
    try {
      var data = await getConversation(convId);
      if (data != null && data['is_scanned'] == true) {
        return true;
      }
    } catch (e) {
      print("Error checking scan status: $e");
    }
    return false;
  }

  /// Get the full scan data (including confirmed_diagnosis)
  Future<Map<String, dynamic>?> getScanData(String convId) async {
    try {
      var data = await getConversation(convId);
      if (data != null && data['is_scanned'] == true) {
        return data;
      }
    } catch (e) {
      print("Error fetching scan data: $e");
    }
    return null;
  }

  /// Download PrepSheet PDF and save to Downloads
  /// Returns the File object if successful
  Future<File?> downloadPrepSheet(String convId, {Map<String, dynamic>? userProfile, String historyJson = '[]'}) async {
    try {
      var response = await http.post(
        Uri.parse("${ApiConstants.generatePrepSheet}/$convId"),
        body: {
          'history': historyJson,
          if (userProfile != null) 'user_profile': jsonEncode(userProfile),
        }
      );
      
      if (response.statusCode == 200) {
        // Use the External Storage Directory for the app. 
        // On Android, this points to Android/data/com.example.ayurcare_app/files
        // This folder is ALWAYS writable by the app without permissions, 
        // and is more accessible to external PDF viewers than the internal app-root.
        Directory? dir;
        if (Platform.isAndroid) {
          dir = await getExternalStorageDirectory();  
        }
        dir ??= await getApplicationDocumentsDirectory();

        String filename = "AyurCare_PrepSheet_$convId.pdf";
        String savePath = "${dir.path}/$filename";
        
        File file = File(savePath);
        await file.writeAsBytes(response.bodyBytes);
        return file;
      }
    } catch (e) {
      print("Error downloading PrepSheet: $e");
    }
    return null;
  }
  
  /// Validate a medical term using AI
  Future<Map<String, dynamic>> validateMedicalTerm(String term, String category) async {
    try {
      var response = await http.post(
        Uri.parse(ApiConstants.validateMedicalTerm),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'term': term,
          'category': category,
        }),
      ).timeout(Duration(seconds: 10)); // Slightly longer timeout for AI
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body); // {corrected: "...", is_valid: true}
      }
    } catch (e) {
      print("Error validating term: $e");
    }
    // Fallback: trust user input if validation fails
    return {'corrected': term, 'is_valid': true};
  }
}
