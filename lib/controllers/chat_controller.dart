import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import 'package:ayurcare_app/models/chat_model.dart';
import 'package:ayurcare_app/models/user_model.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/services/database_service.dart';
import 'package:ayurcare_app/services/chat_service.dart';
import 'package:ayurcare_app/services/firestore_service.dart';
import 'package:open_file/open_file.dart';

class ChatController extends GetxController with WidgetsBindingObserver {
  final ChatService _chatService = ChatService();
  final FirestoreService _firestoreService = FirestoreService();
  DatabaseService get _dbService =>
      Get.find<DatabaseService>(); // For Saving PrepSheet Metadata locally
  final AuthController _authController = Get.find<AuthController>();

  var conversations = <Map<String, dynamic>>[].obs;
  var currentMessages = <ChatMessage>[].obs;
  var currentConversationId = RxnString();

  var isLoading = false.obs;
  var isGeneratingPrepSheet = false.obs;

  // Reactive Keyboard State
  var isKeyboardOpen = false.obs;

  /// Used for Firestore cloud queries (conversation list, history).
  /// Returns the anonymous UUID assigned at registration for privacy.
  String? get _cloudUserId {
    final user = _authController.currentUser.value;
    if (user == null) return "anonymous";
    return user.cloudId; // Strict: null if not yet synced/recovered
  }

  final messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  DateTime? _lastBackgroundTime;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    // Wake Render in the background — don't block conversation loading
    _chatService.pingServer();
    // Load conversations directly from Firestore (instant — no Render dependency)
    loadConversations(autoSelect: true);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      _lastBackgroundTime = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      // If returning after > 15 mins, ping server to wake it up
      if (_lastBackgroundTime != null) {
        final difference = DateTime.now().difference(_lastBackgroundTime!);
        if (difference.inMinutes >= 15) {
          _chatService.pingServer();
        }
      }
      _lastBackgroundTime = null;
    }
  }

  @override
  void didChangeMetrics() {
    final bottomInset = WidgetsBinding.instance.window.viewInsets.bottom;
    bool isOpen = bottomInset > 0.0;
    if (isKeyboardOpen.value != isOpen) {
      isKeyboardOpen.value = isOpen;
    }
  }

  /// Load list of conversations directly from Firestore (instant, no Render dependency)
  Future<void> loadConversations({bool autoSelect = false}) async {
    try {
      isLoading.value = true;
      User? user = _authController.currentUser.value;
      if (user == null) return;

      String? targetId = _cloudUserId;
      if (targetId == null) {
        print("Identity sync pending. Delaying history load.");
        return;
      }

      // Fetch directly from Firestore — works even when Render is sleeping
      var list = await _firestoreService.getConversations(targetId);
      list.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));

      conversations.assignAll(list);

      // Safety fix: If current conversation was deleted
      if (currentConversationId.value != null) {
        bool exists = list.any((c) => c['id'] == currentConversationId.value);
        if (!exists) {
          currentConversationId.value = null;
          currentMessages.clear();
        }
      }

      // Auto-load the latest conversation on startup so users resume where they left off
      if (autoSelect &&
          currentConversationId.value == null &&
          list.isNotEmpty) {
        await selectConversation(list.first['id']);
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Start a new conversation (Server)
  Future<void> startNewConversation() async {
    try {
      isLoading.value = true;
      User? user = _authController.currentUser.value;
      if (user == null) return;

      String? targetId = _cloudUserId;
      if (targetId == null) {
        Get.snackbar("Privacy Lock", "Restoring secure connection... Please wait a moment.");
        return;
      }

      String? newId = await _chatService.startNewConversation(targetId);

      if (newId != null) {
        currentConversationId.value = newId;
        currentMessages.clear();
        loadConversations();
      } else {
        Get.snackbar("Error", "Could not start new chat with server.");
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Select a conversation — loads messages directly from Firestore (no Render dependency)
  Future<void> selectConversation(String id) async {
    try {
      isLoading.value = true;
      currentConversationId.value = id;

      // Fetch directly from Firestore — instant even when Render is sleeping
      var convData = await _firestoreService.getConversation(id);

      List<ChatMessage> parsedMessages = [];
      if (convData != null && convData.containsKey('messages')) {
        var msgs = convData['messages'] as List;
        for (var m in msgs) {
          DateTime ts = DateTime.tryParse(m['timestamp'] ?? '') ?? DateTime.now();

          // Support both Legacy (user/bot) and Modern (role/content) formats
          String? userText = m['user'] ?? (m['role'] == 'user' ? m['content'] : null);
          String? botText = m['bot'] ?? (['bot', 'assistant'].contains(m['role']) ? m['content'] : null);

          if (userText != null && strToString(userText).isNotEmpty) {
            parsedMessages.add(
              ChatMessage(
                userId: _authController.currentUser.value?.id ?? 0,
                message: userText,
                isUser: true,
                timestamp: ts,
              ),
            );
          }
          if (botText != null && strToString(botText).isNotEmpty) {
            parsedMessages.add(
              ChatMessage(
                userId: 0,
                message: botText,
                isUser: false,
                timestamp: ts,
              ),
            );
          }
        }
      }

      currentMessages.assignAll(parsedMessages);
      _scrollToBottom();
    } finally {
      isLoading.value = false;
    }
  }

  // Helper for safe string conversions
  String strToString(dynamic val) => val?.toString() ?? "";

  /// Send Message Statefully (Server Memory)
  Future<void> sendMessage() async {
    String text = messageController.text.trim();
    if (text.isEmpty) return;

    User? currentUser = _authController.currentUser.value;
    if (currentUser == null) return;

    // Check if current chat is verified/closed
    if (currentConversationId.value != null) {
      bool isVerified = await _dbService.isChatVerified(
        currentConversationId.value!,
      );
      if (isVerified) {
        // Force new conversation
        currentConversationId.value = null;
        currentMessages.clear();
      }
    }

    // 1. Instantly process optimistic UI update so the app doesn't freeze or "glitch"
    ChatMessage userMsg = ChatMessage(
      userId: currentUser.id ?? 0,
      message: text,
      isUser: true,
      timestamp: DateTime.now(),
    );
    currentMessages.add(userMsg);
    messageController.clear();
    _scrollToBottom();

    // We let the backend auto-create the conversation ID if we don't have one
    // This turns 2 slow sequential network requests into 1 fast network request!
    String activeConvId = currentConversationId.value ?? "";

    try {
      isLoading.value = true;
      Future.delayed(Duration(milliseconds: 50), () => _scrollToBottom());

      Map<String, dynamic> userProfile = currentUser.toMap();
      // SECURITY: Strip sensitive credentials before sending to LLM context
      userProfile.removeWhere((key, value) => 
        key.contains('password') || key.contains('security_') || key == 'id'
      );

      // We serialize the active UI messages as a fallback.
      // If the Render backend sleeps and wipes its memory,
      // Flutter will inject the active session history back into context.
      String historyJson = jsonEncode(
        currentMessages
            .map(
              (msg) => {
                'role': msg.isUser ? 'user' : 'bot',
                'content': msg.message,
                'timestamp': msg.timestamp.toIso8601String(),
              },
            )
            .toList(),
      );

      print("======== RAG CONTEXT DEBUG ========");
      print("Active Conv ID: $activeConvId");
      print("Sending UI history fallback to backend");
      print("===================================");

      String? targetId = _cloudUserId;
      if (targetId == null) {
        Get.snackbar("Privacy Lock", "Connection still re-hydrating... Please try again in a moment.");
        return;
      }

      // 2. Send network request
      var response = await _chatService.sendMessage(
        text,
        activeConvId,
        targetId,
        userProfile: userProfile,
        historyJson: historyJson,
      );

      if (response != null && response['answer'] != null) {
        String answer = response['answer'];

        // If the backend auto-created a new conversation ID for us, capture it!
        if (currentConversationId.value == null &&
            response['conversation_id'] != null) {
          currentConversationId.value = response['conversation_id'];
          loadConversations(); // refresh the sidebar with the new chat
        }

        // 3. Update UI
        ChatMessage botMsg = ChatMessage(
          userId: 0,
          message: answer,
          isUser: false,
          timestamp: DateTime.now(),
        );
        currentMessages.add(botMsg);
        _scrollToBottom();
      } else {
        Get.snackbar("Error", "Failed to connect to server");
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshChat() async {
    // 1. Refresh History List
    await loadConversations();

    // 2. Refresh Current Message Thread if active
    if (currentConversationId.value != null) {
      await selectConversation(currentConversationId.value!);
    }
  }

  Future<void> deleteConversation(String id) async {
    // 1. Attempt deleting on backend
    await _chatService.deleteConversation(id);

    // 2. Local Cascade: Delete Clinical PrepSheet record
    await _dbService.deletePrepSheetByPayload("AYUR-$id");

    if (currentConversationId.value == id) {
      currentConversationId.value = null;
      currentMessages.clear();
    }
    loadConversations();
  }

  Future<void> deleteAllConversations() async {
    String? targetId = _cloudUserId;
    if (targetId == null || targetId == "anonymous") return;

    // 1. Attempt deleting firmly on backend
    await _chatService.deleteAllConversations(targetId);

    // 2. Local Cascade: Delete ALL clinical records for this user
    var localUser = _authController.currentUser.value;
    if (localUser != null) {
      await _dbService.deleteAllPrepSheets(localUser.id!);
    }

    currentConversationId.value = null;
    currentMessages.clear();
    conversations.clear();
  }

  /// Generate PrepSheet PDF
  Future<void> generatePrepSheet() async {
    if (currentConversationId.value == null) {
      Get.snackbar("Error", "No active conversation to summarize.");
      return;
    }

    isGeneratingPrepSheet.value = true;

    // Get User Profile Data
    Map<String, dynamic>? userProfile;
    var user = _authController.currentUser.value;
    if (user != null) {
      userProfile = user.toMap();
      // SECURITY: Strip sensitive credentials before sending to LLM context
      userProfile.removeWhere((key, value) => 
        key.contains('password') || key.contains('security_') || key == 'id' || key == 'username'
      );
    }

    // Build JSON history array from currentMessages for AI summarizing
    List<Map<String, String>> historyPayload = [];
    for (var msg in currentMessages) {
      historyPayload.add({
        'role': msg.isUser ? 'user' : 'bot',
        'content': msg.message,
      });
    }
    String historyJson = jsonEncode(historyPayload);

    File? file = await _chatService.downloadPrepSheet(
      currentConversationId.value!,
      userProfile: userProfile,
      historyJson: historyJson,
    );
    isGeneratingPrepSheet.value = false;

    if (file != null) {
      Get.snackbar("Success", "PrepSheet saved to ${file.path}");

      // Check for duplicate before inserting
      String payload = "AYUR-${currentConversationId.value}";
      var existing = await _dbService.getPrepSheetByQrPayload(payload);

      if (existing == null) {
        User? user = _authController.currentUser.value;
        if (user != null) {
          Map<String, dynamic> sheet = {
            'user_id': user.id,
            'problem_summary': file.path,
            'generated_advice':
                "PrepSheet PDF for Conversation ${currentConversationId.value}",
            'qr_payload': payload,
            'is_scanned': 0,
            'is_verified': 0,
            'is_validated': 0,
            'created_at': DateTime.now().toIso8601String(),
          };
          await _dbService.insertPrepSheet(sheet);
        }
      }

      // Open the file
      OpenFile.open(file.path);
    } else {
      Get.snackbar("Error", "Failed to generate PrepSheet");
    }
  }

  void _scrollToBottom() {
    Future.delayed(Duration(milliseconds: 100), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}
