import 'dart:io';

class ApiConstants {
  static String get baseUrl {
    // URL for the hosted AyurCare Python server on Render
    return "https://ayurcare-6wcu.onrender.com";
  } 
  
  static String get getConversations => "$baseUrl/get_conversations";
  static String get newConversation => "$baseUrl/new_conversation";
  static String get deleteConversation => "$baseUrl/delete_conversation";
  static String get deleteAllConversations => "$baseUrl/delete_all_conversations";
  static String get sendMessage => "$baseUrl/get";
  static String get getConversation => "$baseUrl/get_conversation";
  static String get generatePrepSheet => "$baseUrl/generate_prepsheet";
  static String get validateMedicalTerm => "$baseUrl/validate_medical_term";
  static String get submitConsultationSummary => "$baseUrl/submit_consultation_summary";
  
  // Identity Shield Endpoints
  static String get checkIdentity => "$baseUrl/identity/check";
  static String get registerIdentity => "$baseUrl/identity/register";
  static String get syncIdentity => "$baseUrl/identity/sync";
  static String get updateIdentityPassword => "$baseUrl/identity/update_password";
}
  