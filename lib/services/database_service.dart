import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

class DatabaseService {
  static Database? _database;
  static final DatabaseService instance = DatabaseService._init();

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('asthmacare.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = '$dbPath/$filePath';
    return await openDatabase(path, version: 3, onCreate: _createDB, onUpgrade: _onUpgrade);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE vault (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          file_name TEXT NOT NULL,
          file_path TEXT NOT NULL,
          file_type TEXT NOT NULL,
          added_at TEXT NOT NULL,
          FOREIGN KEY(user_id) REFERENCES users(id)
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE appointments ADD COLUMN doctor_phone TEXT');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        age INTEGER NOT NULL,
        diagnosis_year INTEGER,
        personal_best_peak_flow INTEGER DEFAULT 380,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE emergency_contacts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        relationship TEXT NOT NULL,
        phone TEXT NOT NULL,
        is_primary INTEGER DEFAULT 1,
        auto_alert INTEGER DEFAULT 1,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE symptoms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        cough INTEGER DEFAULT 0,
        wheezing INTEGER DEFAULT 0,
        shortness_breath INTEGER DEFAULT 0,
        chest_tightness INTEGER DEFAULT 0,
        severity INTEGER NOT NULL,
        trigger_exercise INTEGER DEFAULT 0,
        trigger_cold INTEGER DEFAULT 0,
        trigger_pollen INTEGER DEFAULT 0,
        trigger_dust INTEGER DEFAULT 0,
        trigger_smoke INTEGER DEFAULT 0,
        trigger_stress INTEGER DEFAULT 0,
        trigger_food INTEGER DEFAULT 0,
        notes TEXT,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE medications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        dosage TEXT NOT NULL,
        frequency TEXT NOT NULL,
        remaining_puffs INTEGER DEFAULT 200,
        refill_date TEXT,
        expiry_date TEXT,
        reminders_enabled INTEGER DEFAULT 1,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE medication_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medication_id INTEGER NOT NULL,
        scheduled_time TEXT NOT NULL,
        taken_time TEXT,
        taken INTEGER DEFAULT 0,
        FOREIGN KEY(medication_id) REFERENCES medications(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE peak_flow (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        reading INTEGER NOT NULL,
        zone TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE food_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        food_name TEXT NOT NULL,
        risk_level TEXT NOT NULL,
        triggered_symptoms INTEGER DEFAULT 0,
        notes TEXT,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE voice_assessments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        breathing_rate INTEGER NOT NULL,
        severity_score INTEGER NOT NULL,
        status TEXT NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        doctor_name TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        specialty TEXT,
        doctor_phone TEXT,
        notes TEXT,
        reminder INTEGER DEFAULT 1,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE emergency_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        trigger_type TEXT NOT NULL,
        severity INTEGER NOT NULL,
        action_taken TEXT NOT NULL,
        contacts_notified TEXT,
        location_sent TEXT,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE vault (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        file_name TEXT NOT NULL,
        file_path TEXT NOT NULL,
        file_type TEXT NOT NULL,
        added_at TEXT NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');
  }

  // === USER METHODS ===
  Future<int> insertUser(User user) async {
    final db = await database;
    return db.insert('users', user.toMap());
  }

  Future<User?> getUserByEmail(String email) async {
    final db = await database;
    final maps = await db.query('users', where: 'email = ?', whereArgs: [email]);
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  Future<User?> loginUser(String email, String password) async {
    final db = await database;
    final maps = await db.query('users',
        where: 'email = ? AND password = ?', whereArgs: [email, password]);
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  Future<void> updateUser(User user) async {
    final db = await database;
    await db.update('users', user.toMap(), where: 'id = ?', whereArgs: [user.id]);
  }

  // === EMERGENCY CONTACTS ===
  Future<int> insertEmergencyContact(EmergencyContact contact) async {
    final db = await database;
    return db.insert('emergency_contacts', contact.toMap());
  }

  Future<List<EmergencyContact>> getEmergencyContacts(int userId) async {
    final db = await database;
    final maps = await db.query('emergency_contacts',
        where: 'user_id = ?', whereArgs: [userId]);
    return maps.map((m) => EmergencyContact.fromMap(m)).toList();
  }

  Future<void> deleteEmergencyContact(int id) async {
    final db = await database;
    await db.delete('emergency_contacts', where: 'id = ?', whereArgs: [id]);
  }

  // === SYMPTOMS ===
  Future<int> insertSymptom(Symptom symptom) async {
    final db = await database;
    return db.insert('symptoms', symptom.toMap());
  }

  Future<List<Symptom>> getSymptoms(int userId, {int limit = 30}) async {
    final db = await database;
    final maps = await db.query('symptoms',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC', limit: limit);
    return maps.map((m) => Symptom.fromMap(m)).toList();
  }

  Future<Symptom?> getLatestSymptom(int userId) async {
    final db = await database;
    final maps = await db.query('symptoms',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC', limit: 1);
    if (maps.isEmpty) return null;
    return Symptom.fromMap(maps.first);
  }

  Future<void> deleteSymptom(int id) async {
    final db = await database;
    await db.delete('symptoms', where: 'id = ?', whereArgs: [id]);
  }

  // === MEDICATIONS ===
  Future<int> insertMedication(Medication medication) async {
    final db = await database;
    return db.insert('medications', medication.toMap());
  }

  Future<List<Medication>> getMedications(int userId) async {
    final db = await database;
    final maps = await db.query('medications',
        where: 'user_id = ?', whereArgs: [userId]);
    return maps.map((m) => Medication.fromMap(m)).toList();
  }

  Future<void> updateMedication(Medication medication) async {
    final db = await database;
    await db.update('medications', medication.toMap(),
        where: 'id = ?', whereArgs: [medication.id]);
  }

  Future<void> deleteMedication(int id) async {
    final db = await database;
    await db.delete('medications', where: 'id = ?', whereArgs: [id]);
  }

  // === MEDICATION LOG ===
  Future<int> insertMedicationLog(MedicationLog log) async {
    final db = await database;
    return db.insert('medication_log', log.toMap());
  }

  Future<List<MedicationLog>> getMedicationLogs(int medicationId) async {
    final db = await database;
    final maps = await db.query('medication_log',
        where: 'medication_id = ?', whereArgs: [medicationId],
        orderBy: 'scheduled_time DESC');
    return maps.map((m) => MedicationLog.fromMap(m)).toList();
  }

  Future<void> updateMedicationLog(MedicationLog log) async {
    final db = await database;
    await db.update('medication_log', log.toMap(),
        where: 'id = ?', whereArgs: [log.id]);
  }

  // === PEAK FLOW ===
  Future<int> insertPeakFlow(PeakFlow peakFlow) async {
    final db = await database;
    return db.insert('peak_flow', peakFlow.toMap());
  }

  Future<List<PeakFlow>> getPeakFlows(int userId, {int limit = 7}) async {
    final db = await database;
    final maps = await db.query('peak_flow',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC', limit: limit);
    return maps.map((m) => PeakFlow.fromMap(m)).toList();
  }

  Future<PeakFlow?> getLatestPeakFlow(int userId) async {
    final db = await database;
    final maps = await db.query('peak_flow',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC', limit: 1);
    if (maps.isEmpty) return null;
    return PeakFlow.fromMap(maps.first);
  }

  Future<void> deletePeakFlow(int id) async {
    final db = await database;
    await db.delete('peak_flow', where: 'id = ?', whereArgs: [id]);
  }

  // === FOOD LOG ===
  Future<int> insertFoodLog(FoodLog foodLog) async {
    final db = await database;
    return db.insert('food_log', foodLog.toMap());
  }

  Future<List<FoodLog>> getFoodLogs(int userId, {int limit = 10}) async {
    final db = await database;
    final maps = await db.query('food_log',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC', limit: limit);
    return maps.map((m) => FoodLog.fromMap(m)).toList();
  }

  Future<void> deleteFoodLog(int id) async {
    final db = await database;
    await db.delete('food_log', where: 'id = ?', whereArgs: [id]);
  }

  // === VOICE ASSESSMENTS ===
  Future<int> insertVoiceAssessment(VoiceAssessment assessment) async {
    final db = await database;
    return db.insert('voice_assessments', assessment.toMap());
  }

  Future<VoiceAssessment?> getLatestVoiceAssessment(int userId) async {
    final db = await database;
    final maps = await db.query('voice_assessments',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC', limit: 1);
    if (maps.isEmpty) return null;
    return VoiceAssessment.fromMap(maps.first);
  }

  Future<List<VoiceAssessment>> getVoiceAssessments(int userId) async {
    final db = await database;
    final maps = await db.query('voice_assessments',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC');
    return maps.map((m) => VoiceAssessment.fromMap(m)).toList();
  }

  Future<void> deleteVoiceAssessment(int id) async {
    final db = await database;
    await db.delete('voice_assessments', where: 'id = ?', whereArgs: [id]);
  }

  // === APPOINTMENTS ===
  Future<int> insertAppointment(Appointment appointment) async {
    final db = await database;
    return db.insert('appointments', appointment.toMap());
  }

  Future<List<Appointment>> getAppointments(int userId) async {
    final db = await database;
    final maps = await db.query('appointments',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date ASC');
    return maps.map((m) => Appointment.fromMap(m)).toList();
  }

  Future<void> deleteAppointment(int id) async {
    final db = await database;
    await db.delete('appointments', where: 'id = ?', whereArgs: [id]);
  }

  // === EMERGENCY HISTORY ===
  Future<int> insertEmergencyEvent(EmergencyEvent event) async {
    final db = await database;
    return db.insert('emergency_history', event.toMap());
  }

  Future<List<EmergencyEvent>> getEmergencyHistory(int userId) async {
    final db = await database;
    final maps = await db.query('emergency_history',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'date DESC');
    return maps.map((m) => EmergencyEvent.fromMap(m)).toList();
  }

  // === VAULT ===
  Future<int> insertVaultItem(VaultItem item) async {
    final db = await database;
    return db.insert('vault', item.toMap());
  }

  Future<List<VaultItem>> getVaultItems(int userId) async {
    final db = await database;
    final maps = await db.query('vault',
        where: 'user_id = ?', whereArgs: [userId],
        orderBy: 'added_at DESC');
    return maps.map((m) => VaultItem.fromMap(m)).toList();
  }

  Future<void> deleteVaultItem(int id) async {
    final db = await database;
    await db.delete('vault', where: 'id = ?', whereArgs: [id]);
  }
}
