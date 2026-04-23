import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:get/get.dart';

class DatabaseService extends GetxService {
  late Database _db;
  static const int _version = 12;

  Future<DatabaseService> init() async {
    _db = await _initDb();
    return this;
  }

  Future<Database> _initDb() async {
    var databasesPath = await getDatabasesPath();
    String path = join(databasesPath, 'ayurcare.db');

    return await openDatabase(
      path,
      version: _version,
      onCreate: (Database db, int version) async {
        await _createTables(db);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        if (oldVersion < 2) {
          try {
             await db.execute('ALTER TABLE prep_sheets ADD COLUMN is_scanned INTEGER DEFAULT 0');
          } catch (e) {
             print("Migration error v2: $e");
          }
        }
        if (oldVersion < 3) {
           List<String> newCols = [
             'ALTER TABLE users ADD COLUMN age_range TEXT',
             'ALTER TABLE users ADD COLUMN diet TEXT',
             'ALTER TABLE users ADD COLUMN sleep_quality TEXT',
             'ALTER TABLE users ADD COLUMN exercise_frequency TEXT',
             'ALTER TABLE users ADD COLUMN addictions TEXT'
           ];
           for (var sql in newCols) {
             try {
               await db.execute(sql);
             } catch (e) {
               print("Migration error v3: $e");
             }
           }
        }
        if (oldVersion < 11) {
          try {
             await db.execute('ALTER TABLE users ADD COLUMN cloud_id TEXT');
          } catch (e) {
             print("Migration error v11: $e");
          }
        }
        if (oldVersion < 5) {
          try {
             await db.execute('ALTER TABLE prep_sheets ADD COLUMN validated_at TEXT');
          } catch (e) {
             print("Migration error v5: $e");
          }
        }
        if (oldVersion < 6) {
           List<String> secCols = [
             'ALTER TABLE users ADD COLUMN security_question_1 TEXT DEFAULT ""',
             'ALTER TABLE users ADD COLUMN security_answer_1 TEXT DEFAULT ""',
             'ALTER TABLE users ADD COLUMN security_question_2 TEXT DEFAULT ""',
             'ALTER TABLE users ADD COLUMN security_answer_2 TEXT DEFAULT ""',
             'ALTER TABLE users ADD COLUMN security_question_3 TEXT DEFAULT ""',
             'ALTER TABLE users ADD COLUMN security_answer_3 TEXT DEFAULT ""'
           ];
           for (var sql in secCols) {
             try {
                await db.execute(sql);
                // Attempt to migrate old data if exists
                if (sql.contains('security_question_1')) {
                   try { await db.execute('UPDATE users SET security_question_1 = security_question'); } catch (e) {}
                }
                if (sql.contains('security_answer_1')) {
                   try { await db.execute('UPDATE users SET security_answer_1 = security_answer'); } catch (e) {}
                }
             } catch (e) {
                print("Migration error v6: $e");
             }
           }
        }
        if (oldVersion < 7) {
           // Provide a safety net for users who installed fresh on v5 or v6 
           // and missed the v3/v4 column alter migrations because they weren't in _createTables.
           List<String> missedCols = [
             'ALTER TABLE users ADD COLUMN age_range TEXT',
             'ALTER TABLE users ADD COLUMN diet TEXT',
             'ALTER TABLE users ADD COLUMN sleep_quality TEXT',
             'ALTER TABLE users ADD COLUMN exercise_frequency TEXT',
             'ALTER TABLE users ADD COLUMN addictions TEXT',
             'ALTER TABLE users ADD COLUMN current_medications TEXT',
           ];
           for (var sql in missedCols) {
             try {
               await db.execute(sql);
             } catch (e) {
               // Ignore duplicate column errors if they already exist
               print("Migration error v7 (likely harmless duplicate): $e");
             }
           }
        }
        if (oldVersion < 8) {
           try {
             await db.execute('ALTER TABLE chat_logs ADD COLUMN conversation_id TEXT');
           } catch (e) {
             print("Migration error v8: $e");
           }
        }
        if (oldVersion < 9) {
           try {
             await db.execute('ALTER TABLE users ADD COLUMN gender TEXT');
           } catch (e) {
             print("Migration error v9: $e");
           }
        }
        if (oldVersion < 10) {
           try {
             await db.execute('ALTER TABLE prep_sheets ADD COLUMN confirmed_diagnosis TEXT');
           } catch (e) {
             print("Migration error v10: $e");
           }
        }
        if (oldVersion < 12) {
           try {
             await db.execute('ALTER TABLE prep_sheets ADD COLUMN practitioner_notes TEXT');
             print("Migration successful: Added practitioner_notes to prep_sheets");
           } catch (e) {
             print("Migration error v12: $e");
           }
        }
        if (oldVersion < 13) {
           try {
             await db.execute('ALTER TABLE prep_sheets ADD COLUMN is_verified INTEGER DEFAULT 0');
             print("Migration successful: Added is_verified to prep_sheets");
           } catch (e) {
             print("Migration error v13: $e");
           }
        }
      },
    );
  }

  Future<void> _createTables(Database db) async {
        // Users Table
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE NOT NULL,
            password TEXT NOT NULL,
            security_question_1 TEXT NOT NULL,
            security_answer_1 TEXT NOT NULL,
            security_question_2 TEXT NOT NULL,
            security_answer_2 TEXT NOT NULL,
            security_question_3 TEXT NOT NULL,
            security_answer_3 TEXT NOT NULL,
            age INTEGER,
            age_range TEXT,
            allergies TEXT,
            medical_conditions TEXT,
            current_medications TEXT,
            medical_history TEXT,
            dosha TEXT,
            diet TEXT,
            sleep_quality TEXT,
            exercise_frequency TEXT,
            addictions TEXT,
            gender TEXT,
            cloud_id TEXT
          )
        ''');

        // Chat Logs Table
        await db.execute('''
          CREATE TABLE chat_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            conversation_id TEXT NOT NULL,
            message TEXT NOT NULL,
            is_user INTEGER NOT NULL, -- 1 for user, 0 for bot
            timestamp TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users (id)
          )
        ''');
        // Prep Sheets / Consultation Table
        await db.execute('''
          CREATE TABLE prep_sheets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            problem_summary TEXT,
            generated_advice TEXT,
            qr_payload TEXT UNIQUE,
            is_validated INTEGER DEFAULT 0, -- 0 for false, 1 for true (Patient Acknowledgment)
            is_scanned INTEGER DEFAULT 0,   -- 0 for false, 1 for true (Portal Arrival)
            is_verified INTEGER DEFAULT 0,  -- 0 for false, 1 for true (Practitioner Sign-off)
            prescription_path TEXT,
            feedback TEXT,
            confirmed_diagnosis TEXT,
            practitioner_notes TEXT,
            created_at TEXT NOT NULL,
            validated_at TEXT,
            FOREIGN KEY (user_id) REFERENCES users (id)
          )
        ''');
  }

  Database get db => _db;

  // --- Helper Methods ---

  // User Helpers
  Future<int> insertUser(Map<String, dynamic> user) async {
    return await _db.insert('users', user);
  }

  Future<Map<String, dynamic>?> getUser(String username) async {
    var res = await _db.query('users', where: 'username = ?', whereArgs: [username]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> updateUser(Map<String, dynamic> user) async {
    return await _db.update(
      'users', 
      user, 
      where: 'id = ?', 
      whereArgs: [user['id']]
    );
  }

  Future<Map<String, dynamic>?> getUserById(int id) async {
    List<Map<String, dynamic>> results = await _db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> updateUserProfile(int id, Map<String, dynamic> updates) async {
    return await _db.update(
      'users',
      updates,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  Future<int> updateUserPassword(String username, String newPassword) async {
    return await _db.update(
        'users',
        {'password': newPassword},
        where: 'username = ?',
        whereArgs: [username]
    );
  }

  // Chat Helpers
  Future<int> insertChat(Map<String, dynamic> chat) async {
    return await _db.insert('chat_logs', chat);
  }

  Future<List<Map<String, dynamic>>> getChats(String conversationId) async {
    return await _db.query(
      'chat_logs',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'timestamp ASC',
    );
  }

  Future<void> deleteChatHistory(String conversationId) async {
    await _db.delete(
      'chat_logs',
      where: 'conversation_id = ?',
      whereArgs: [conversationId]
    );
  }
  
  Future<void> deleteAllUserChats(int userId) async {
    await _db.delete(
      'chat_logs',
      where: 'user_id = ?',
      whereArgs: [userId]
    );
  }

  // PrepSheet Helpers
  Future<int> insertPrepSheet(Map<String, dynamic> sheet) async {
    return await _db.insert(
      'prep_sheets', 
      sheet,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getPrepSheets(int userId) async {
    return await _db.query(
      'prep_sheets',
      where: 'user_id = ?', 
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  /// Pending sheets are those that are NOT yet validated by the practitioner.
  /// We keep polling the cloud for these until is_validated becomes 1.
  /// Pending sheets are those where the Practitioner hasn't SIGNED OFF (Verified) yet,
  /// OR the Patient hasn't Acknowledged (Validated) the record yet.
  Future<List<Map<String, dynamic>>> getPendingPrepSheets(int userId) async {
    return await _db.query(
      'prep_sheets',
      where: 'user_id = ? AND is_verified = 0 AND is_validated = 0',
      whereArgs: [userId],
    );
  }
  
  Future<int> countAllPrepSheets() async {
    try {
      var x = await _db.rawQuery('SELECT COUNT(*) FROM prep_sheets');
      return Sqflite.firstIntValue(x) ?? 0;
    } catch (e) {
      return 0;
    }
  }

  /// Update a PrepSheet with data received from a Cloud Poll/Scan check
  Future<bool> updatePrepSheetStatus(String qrPayload, {
    int? isScanned, 
    int? isVerified,
    int? isValidated,
    String? diagnosis,
    String? practitionerNotes,
    String? validatedAt,
  }) async {
    Map<String, dynamic> updates = {};
    if (isScanned != null) updates['is_scanned'] = isScanned;
    if (isVerified != null) updates['is_verified'] = isVerified;
    if (isValidated != null) updates['is_validated'] = isValidated;
    if (diagnosis != null) updates['confirmed_diagnosis'] = diagnosis;
    if (practitionerNotes != null) updates['practitioner_notes'] = practitionerNotes;
    if (validatedAt != null) updates['validated_at'] = validatedAt;

    if (updates.isEmpty) return false;

    int count = await _db.update(
      'prep_sheets',
      updates,
      where: 'qr_payload = ?',
      whereArgs: [qrPayload],
    );
    return count > 0;
  }

  
  // Legacy alias for compatibility during refactor
  @Deprecated('Use updatePrepSheetStatus instead')
  Future<bool> scanPrepSheet(String qrPayload, {String? diagnosis}) async {
    return await updatePrepSheetStatus(qrPayload, isScanned: 1, diagnosis: diagnosis);
  }

  Future<Map<String, dynamic>?> getPrepSheetByQrPayload(String qrPayload) async {
    List<Map<String, dynamic>> results = await _db.query(
      'prep_sheets',
      where: 'qr_payload = ?',
      whereArgs: [qrPayload],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<bool> isChatVerified(String convId) async {
    // Check if any prep sheet for this conversation is validated
    final result = await _db.query(
      'prep_sheets',
      where: 'qr_payload = ? AND is_validated = 1',
      whereArgs: ['AYUR-$convId'],
    );
    return result.isNotEmpty;
  }

  Future<void> deleteExpiredPrepSheets() async {
    // Delete items older than 3 days (72 hours) AND NOT SCANNED AND NOT VALIDATED
    // If it was scanned by a doctor, we keep it as history even if not fully validated.
    final cutoff = DateTime.now().subtract(Duration(days: 3)).toIso8601String();
    await _db.delete(
      'prep_sheets',
      where: 'created_at < ? AND is_scanned = 0 AND is_validated = 0',
      whereArgs: [cutoff],
    );
  }

  // Remove duplicates, keeping the latest one for each payload
  Future<void> removeDuplicatePrepSheets() async {
    // 1. Get all payloads that have count > 1
    final duplicates = await _db.rawQuery('''
      SELECT qr_payload, COUNT(*) as c 
      FROM prep_sheets 
      GROUP BY qr_payload 
      HAVING c > 1
    ''');

    for (var row in duplicates) {
      String payload = row['qr_payload'] as String;
      // 2. Get all entries for this payload, ordered by created_at DESC
      List<Map<String, dynamic>> entries = await _db.query(
        'prep_sheets',
        where: 'qr_payload = ?',
        whereArgs: [payload],
        orderBy: 'created_at DESC',
      );

      // 3. Keep first (latest), delete others
      for (int i = 1; i < entries.length; i++) {
        await _db.delete('prep_sheets', where: 'id = ?', whereArgs: [entries[i]['id']]);
      }
    }
  }

  Future<int> updatePrepSheetValidation(int id, String prescriptionPath, String feedback) async {
    return await _db.update(
      'prep_sheets',
      {
        'is_validated': 1,
        'prescription_path': prescriptionPath,
        'feedback': feedback,
        'validated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deletePrepSheetByPayload(String payload) async {
    await _db.delete(
      'prep_sheets',
      where: 'qr_payload = ?',
      whereArgs: [payload],
    );
  }

  Future<void> deleteAllPrepSheets(int userId) async {
    await _db.delete(
      'prep_sheets',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}
