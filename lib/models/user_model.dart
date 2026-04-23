class User {
  int? id;
  String username;
  String password;
  
  // Security Questions
  String securityQuestion1;
  String securityAnswer1;
  String securityQuestion2;
  String securityAnswer2;
  String securityQuestion3;
  String securityAnswer3;
  
  // Profile Fields
  String? ageRange; 
  String? allergies; // Stored as CSV
  String? medicalConditions; // Stored as CSV
  String? currentMedications; // Stored as CSV
  String? medicalHistory;
  String? dosha;
  
  // New Lifestyle Fields
  String? diet;
  String? sleepQuality;
  String? exerciseFrequency;
  String? addictions;
  String? gender;
  String? cloudId; // The anonymous cloud key

  User({
    this.id,
    required this.username,
    required this.password,
    required this.securityQuestion1,
    required this.securityAnswer1,
    required this.securityQuestion2,
    required this.securityAnswer2,
    required this.securityQuestion3,
    required this.securityAnswer3,
    this.ageRange,
    this.allergies,
    this.medicalConditions,
    this.currentMedications,
    this.medicalHistory,
    this.dosha,
    this.diet,
    this.sleepQuality,
    this.exerciseFrequency,
    this.addictions,
    this.gender,
    this.cloudId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'security_question_1': securityQuestion1,
      'security_answer_1': securityAnswer1,
      'security_question_2': securityQuestion2,
      'security_answer_2': securityAnswer2,
      'security_question_3': securityQuestion3,
      'security_answer_3': securityAnswer3,
      'age_range': ageRange,
      'allergies': allergies,
      'medical_conditions': medicalConditions,
      'current_medications': currentMedications,
      'medical_history': medicalHistory,
      'dosha': dosha,
      'diet': diet,
      'sleep_quality': sleepQuality,
      'exercise_frequency': exerciseFrequency,
      'addictions': addictions,
      'gender': gender,
      'cloud_id': cloudId,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      username: map['username'],
      password: map['password'],
      // Support legacy single question fallback if needed, but primarily use numbered keys
      securityQuestion1: map['security_question_1'] ?? map['security_question'] ?? '', 
      securityAnswer1: map['security_answer_1'] ?? map['security_answer'] ?? '',
      securityQuestion2: map['security_question_2'] ?? '',
      securityAnswer2: map['security_answer_2'] ?? '',
      securityQuestion3: map['security_question_3'] ?? '',
      securityAnswer3: map['security_answer_3'] ?? '',
      ageRange: map['age_range'],
      allergies: map['allergies'],
      medicalConditions: map['medical_conditions'],
      currentMedications: map['current_medications'],
      medicalHistory: map['medical_history'],
      dosha: map['dosha'],
      diet: map['diet'],
      sleepQuality: map['sleep_quality'],
      exerciseFrequency: map['exercise_frequency'],
      addictions: map['addictions'],
      gender: map['gender'],
      cloudId: map['cloud_id'],
    );
  }
}
