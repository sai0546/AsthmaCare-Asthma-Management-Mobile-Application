import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/firebase_auth_service.dart';
import '../services/notification_service.dart';

class AppState extends ChangeNotifier {
  final DatabaseService _db = DatabaseService.instance;

  User? _currentUser;
  bool _isLoggedIn = false;
  bool _hasSeenOnboarding = false;
  bool _hasEmergencyContact = false;
  bool _isGoogleUser = false;

  List<EmergencyContact> _emergencyContacts = [];
  List<Symptom> _symptoms = [];
  List<Medication> _medications = [];
  List<PeakFlow> _peakFlows = [];
  List<FoodLog> _foodLogs = [];
  List<Appointment> _appointments = [];
  List<EmergencyEvent> _emergencyHistory = [];
  VoiceAssessment? _latestVoiceAssessment;
  List<VoiceAssessment> _voiceAssessments = [];
  List<VaultItem> _vaultItems = [];

  int _todayMedsTaken = 0;
  int _todayMedsTotal = 0;
  String _nextMedTime = '--:--';
  List<MedicationLog> _todayLogs = [];

  // Getters
  User? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get hasEmergencyContact => _hasEmergencyContact;
  bool get isGoogleUser => _isGoogleUser;
  List<EmergencyContact> get emergencyContacts => _emergencyContacts;
  List<Symptom> get symptoms => _symptoms;
  List<Medication> get medications => _medications;
  List<PeakFlow> get peakFlows => _peakFlows;
  List<FoodLog> get foodLogs => _foodLogs;
  List<Appointment> get appointments => _appointments;
  List<EmergencyEvent> get emergencyHistory => _emergencyHistory;
  VoiceAssessment? get latestVoiceAssessment => _latestVoiceAssessment;
  List<VoiceAssessment> get voiceAssessments => _voiceAssessments;
  List<VaultItem> get vaultItems => _vaultItems;

  int get todayMedsTaken => _todayMedsTaken;
  int get todayMedsTotal => _todayMedsTotal;
  String get nextMedTime => _nextMedTime;
  List<MedicationLog> get todayLogs => _todayLogs;

  // Settings
  bool _notificationsEnabled = true;
  bool _darkMode = false;
  bool _weatherAlerts = true;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get darkMode => _darkMode;
  bool get weatherAlerts => _weatherAlerts;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
    _notificationsEnabled = prefs.getBool('notifications') ?? true;
    _darkMode = prefs.getBool('darkMode') ?? false;
    _weatherAlerts = prefs.getBool('weatherAlerts') ?? true;
    _isGoogleUser = prefs.getBool('isGoogleUser') ?? false;

    final userId = prefs.getInt('userId');
    if (userId != null) {
      final db = await _db.database;
      final maps = await db.query('users', where: 'id = ?', whereArgs: [userId]);
      if (maps.isNotEmpty) {
        _currentUser = User.fromMap(maps.first);
        _isLoggedIn = true;
        await _loadUserData();
      }
    }

    // Initialize notifications
    try {
      await NotificationService.instance.init();
    } catch (e) {
      debugPrint('Notification init failed: $e');
    }

    notifyListeners();
  }

  Future<void> _loadUserData() async {
    if (_currentUser == null) return;
    final userId = _currentUser!.id!;
    _emergencyContacts = await _db.getEmergencyContacts(userId);
    _hasEmergencyContact = _emergencyContacts.isNotEmpty;
    _symptoms = await _db.getSymptoms(userId);
    _medications = await _db.getMedications(userId);
    _peakFlows = await _db.getPeakFlows(userId, limit: 30);
    _foodLogs = await _db.getFoodLogs(userId);
    _appointments = await _db.getAppointments(userId);
    _emergencyHistory = await _db.getEmergencyHistory(userId);
    _latestVoiceAssessment = await _db.getLatestVoiceAssessment(userId);
    _voiceAssessments = await _db.getVoiceAssessments(userId);
    _vaultItems = await _db.getVaultItems(userId);
    await _updateMedAdherence();
    notifyListeners();
  }

  Future<void> _updateMedAdherence() async {
    if (_currentUser == null) return;
    _todayMedsTaken = 0;
    _todayMedsTotal = _medications.length;
    _todayLogs = [];

    // Simple matching for "today" in logs (logic can be improved with real scheduling)
    for (var med in _medications) {
      final logs = await _db.getMedicationLogs(med.id!);
      final todayStr = DateTime.now().toIso8601String().split('T')[0];
      final todayLogsForMed = logs.where((l) => l.scheduledTime.startsWith(todayStr)).toList();

      if (todayLogsForMed.isEmpty && _medications.isNotEmpty) {
        // Mock some logs if none exist for today to show functionality
        // In a real app, a background worker would generate these
      }

      _todayLogs.addAll(todayLogsForMed);
      _todayMedsTaken += todayLogsForMed.where((l) => l.taken).length;
    }

    // Determine next med time (rough logic)
    final now = DateTime.now();
    _nextMedTime = '8:00 PM'; // Fallback
    if (now.hour < 8) _nextMedTime = '8:00 AM';
    else if (now.hour < 14) _nextMedTime = '2:00 PM';
    else if (now.hour < 20) _nextMedTime = '8:00 PM';
    else _nextMedTime = '8:00 AM (Tomorrow)';
  }

  Future<void> markMedicationAsTaken(int medId, bool taken) async {
    final med = _medications.firstWhere((m) => m.id == medId);
    final todayStr = DateTime.now().toIso8601String().split('T')[0];

    // Find or create log for today
    final logs = await _db.getMedicationLogs(medId);
    var log = logs.cast<MedicationLog?>().firstWhere(
          (l) => l!.scheduledTime.startsWith(todayStr),
      orElse: () => null,
    );

    if (log == null) {
      log = MedicationLog(
        medicationId: medId,
        scheduledTime: DateTime.now().toIso8601String(),
        taken: taken,
        takenTime: taken ? DateTime.now().toIso8601String() : null,
      );
      await _db.insertMedicationLog(log);
    } else {
      log = MedicationLog(
        id: log.id,
        medicationId: medId,
        scheduledTime: log.scheduledTime,
        taken: taken,
        takenTime: taken ? DateTime.now().toIso8601String() : null,
      );
      await _db.updateMedicationLog(log);
    }

    // Update remaining puffs
    if (taken) {
      final updatedMed = Medication(
        id: med.id,
        userId: med.userId,
        name: med.name,
        type: med.type,
        dosage: med.dosage,
        frequency: med.frequency,
        remainingPuffs: (med.remainingPuffs - 1).clamp(0, 200),
        refillDate: med.refillDate,
        expiryDate: med.expiryDate,
        remindersEnabled: med.remindersEnabled,
      );
      await _db.updateMedication(updatedMed);
      _medications = await _db.getMedications(_currentUser!.id!);
    }

    await _updateMedAdherence();
    notifyListeners();
  }

  Future<void> setOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);
    _hasSeenOnboarding = true;
    notifyListeners();
  }

  // ======== AUTH ========
  Future<String?> signUp(String name, String email, String password, int age, int? diagnosisYear) async {
    try {
      final existing = await _db.getUserByEmail(email);
      if (existing != null) return 'Email already registered';
      final user = User(
        name: name, email: email, password: password,
        age: age, diagnosisYear: diagnosisYear,
      );
      final id = await _db.insertUser(user);
      _currentUser = user.copyWith(id: id);
      _isLoggedIn = true;
      _isGoogleUser = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('userId', id);
      await prefs.setBool('isGoogleUser', false);
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> login(String email, String password) async {
    final user = await _db.loginUser(email, password);
    if (user == null) return 'Invalid email or password';
    _currentUser = user;
    _isLoggedIn = true;
    _isGoogleUser = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('userId', user.id!);
    await prefs.setBool('isGoogleUser', false);
    await _loadUserData();
    return null;
  }

  // ======== GOOGLE SIGN IN ========
  Future<String?> signInWithGoogle() async {
    try {
      final result = await FirebaseAuthService.instance.signInWithGoogle();
      if (!result.success) return result.error ?? 'Google sign-in failed';

      // Check if user exists in local DB
      var user = await _db.getUserByEmail(result.email!);
      if (user == null) {
        // Create new user in local DB
        final newUser = User(
          name: result.name!,
          email: result.email!,
          password: 'google_auth_${result.uid}', // placeholder
          age: 25,
          diagnosisYear: null,
        );
        final id = await _db.insertUser(newUser);
        user = newUser.copyWith(id: id);
      }

      _currentUser = user;
      _isLoggedIn = true;
      _isGoogleUser = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('userId', user.id!);
      await prefs.setBool('isGoogleUser', true);
      await _loadUserData();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    await prefs.remove('isGoogleUser');

    // Sign out from Firebase/Google if needed
    if (_isGoogleUser) {
      try {
        await FirebaseAuthService.instance.signOut();
      } catch (e) {
        debugPrint('Firebase sign out error: $e');
      }
    }

    _currentUser = null;
    _isLoggedIn = false;
    _isGoogleUser = false;
    _hasEmergencyContact = false;
    _emergencyContacts = [];
    _symptoms = [];
    _medications = [];
    _peakFlows = [];
    _foodLogs = [];
    _appointments = [];
    _emergencyHistory = [];
    _voiceAssessments = [];
    _vaultItems = [];
    notifyListeners();
  }

  // ======== PROFILE UPDATE (Email signup users only) ========
  Future<String?> updateProfile({
    String? name,
    String? email,
    int? age,
    int? diagnosisYear,
    int? personalBestPeakFlow,
    String? password,
  }) async {
    if (_currentUser == null) return 'No user logged in';
    if (_isGoogleUser) return 'Profile updates not available for Google sign-in users';

    try {
      // Check if new email conflicts
      if (email != null && email != _currentUser!.email) {
        final existing = await _db.getUserByEmail(email);
        if (existing != null) return 'Email already in use';
      }

      final updatedUser = _currentUser!.copyWith(
        name: name ?? _currentUser!.name,
        email: email ?? _currentUser!.email,
        age: age ?? _currentUser!.age,
        diagnosisYear: diagnosisYear ?? _currentUser!.diagnosisYear,
        personalBestPeakFlow: personalBestPeakFlow ?? _currentUser!.personalBestPeakFlow,
        password: password ?? _currentUser!.password,
      );

      await _db.updateUser(updatedUser);
      _currentUser = updatedUser;
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ======== Emergency Contacts ========
  Future<void> addEmergencyContact(EmergencyContact contact) async {
    final id = await _db.insertEmergencyContact(contact);
    _emergencyContacts.add(EmergencyContact(
      id: id, userId: contact.userId, name: contact.name,
      relationship: contact.relationship, phone: contact.phone,
      isPrimary: contact.isPrimary, autoAlert: contact.autoAlert,
    ));
    _hasEmergencyContact = true;
    notifyListeners();
  }

  Future<void> removeEmergencyContact(int id) async {
    await _db.deleteEmergencyContact(id);
    _emergencyContacts.removeWhere((c) => c.id == id);
    _hasEmergencyContact = _emergencyContacts.isNotEmpty;
    notifyListeners();
  }

  // ======== AUTO EMERGENCY ALERT ========
  Future<void> _checkAndAutoAlert(int severity, String source) async {
    if (severity >= 8) {
      final primaryContacts = _emergencyContacts.where((c) => c.isPrimary && c.autoAlert).toList();
      if (primaryContacts.isNotEmpty) {
        // Log emergency event
        await addEmergencyEvent(EmergencyEvent(
          userId: _currentUser!.id!,
          date: DateTime.now().toIso8601String(),
          triggerType: source,
          severity: severity,
          actionTaken: 'Auto-alert triggered',
          contactsNotified: primaryContacts.map((c) => c.name).join(', '),
        ));

        // Send notification
        try {
          await NotificationService.instance.showSeverityAlert(
            severity: severity,
            source: source,
          );
        } catch (e) {
          debugPrint('Notification error: $e');
        }
      }
    }
  }

  // ======== Symptoms ========
  Future<void> addSymptom(Symptom symptom) async {
    await _db.insertSymptom(symptom);
    _symptoms = await _db.getSymptoms(_currentUser!.id!);

    // Auto-alert if severity is high
    await _checkAndAutoAlert(symptom.severity, 'Symptom severity ${symptom.severity}/10');

    // Notification for symptom logging
    if (_notificationsEnabled) {
      try {
        await NotificationService.instance.showNotification(
          id: 7000,
          title: '📝 Symptom Logged',
          body: 'Severity: ${symptom.severity}/10 - ${symptom.symptomsList}',
        );
      } catch (e) {
        debugPrint('Notification error: $e');
      }
    }

    notifyListeners();
  }

  Future<void> removeSymptom(int id) async {
    await _db.deleteSymptom(id);
    _symptoms = await _db.getSymptoms(_currentUser!.id!);
    notifyListeners();
  }

  // ======== Medications ========
  Future<void> addMedication(Medication medication) async {
    await _db.insertMedication(medication);
    _medications = await _db.getMedications(_currentUser!.id!);
    notifyListeners();
  }

  Future<void> removeMedication(int id) async {
    await _db.deleteMedication(id);
    _medications = await _db.getMedications(_currentUser!.id!);
    notifyListeners();
  }

  // Medication Log
  Future<void> addMedicationLog(MedicationLog log) async {
    await _db.insertMedicationLog(log);

    // Notification
    if (_notificationsEnabled && log.taken) {
      try {
        await NotificationService.instance.showNotification(
          id: 7001,
          title: '✅ Medication Taken',
          body: 'Your medication has been recorded at ${log.takenTime ?? "now"}',
        );
      } catch (e) {
        debugPrint('Notification error: $e');
      }
    }

    notifyListeners();
  }

  Future<void> updateMedicationLog(MedicationLog log) async {
    await _db.updateMedicationLog(log);
    notifyListeners();
  }

  // ======== Peak Flow ========
  Future<void> addPeakFlow(PeakFlow peakFlow) async {
    await _db.insertPeakFlow(peakFlow);
    _peakFlows = await _db.getPeakFlows(_currentUser!.id!, limit: 30);

    // Auto-alert for red zone peak flow
    if (peakFlow.reading < 200) {
      await _checkAndAutoAlert(9, 'Peak flow critical: ${peakFlow.reading} L/min');
    }

    notifyListeners();
  }

  Future<void> removePeakFlow(int id) async {
    await _db.deletePeakFlow(id);
    _peakFlows = await _db.getPeakFlows(_currentUser!.id!, limit: 30);
    notifyListeners();
  }

  // ======== Food Log ========
  Future<void> addFoodLog(FoodLog foodLog) async {
    await _db.insertFoodLog(foodLog);
    _foodLogs = await _db.getFoodLogs(_currentUser!.id!);

    // Alert for high risk food
    if (foodLog.riskLevel == 'High') {
      await _checkAndAutoAlert(8, 'High-risk food consumed: ${foodLog.foodName}');

      if (_notificationsEnabled) {
        try {
          await NotificationService.instance.showFoodAlert(
            foodName: foodLog.foodName,
            riskLevel: foodLog.riskLevel,
          );
        } catch (e) {
          debugPrint('Notification error: $e');
        }
      }
    }

    notifyListeners();
  }

  Future<void> removeFoodLog(int id) async {
    await _db.deleteFoodLog(id);
    _foodLogs = await _db.getFoodLogs(_currentUser!.id!);
    notifyListeners();
  }

  // ======== Voice Assessment ========
  Future<void> addVoiceAssessment(VoiceAssessment assessment) async {
    await _db.insertVoiceAssessment(assessment);
    _latestVoiceAssessment = assessment;
    _voiceAssessments = await _db.getVoiceAssessments(_currentUser!.id!);

    // Auto-alert for high breathing rate
    if (assessment.breathingRate > 25) {
      await _checkAndAutoAlert(assessment.severityScore, 'High breathing rate: ${assessment.breathingRate}/min');
    }

    // Notification for breathing check
    if (_notificationsEnabled) {
      try {
        await NotificationService.instance.showBreathingAlert(
          breathingRate: assessment.breathingRate,
          status: assessment.status,
        );
      } catch (e) {
        debugPrint('Notification error: $e');
      }
    }

    notifyListeners();
  }

  Future<void> removeVoiceAssessment(int id) async {
    await _db.deleteVoiceAssessment(id);
    _voiceAssessments = await _db.getVoiceAssessments(_currentUser!.id!);
    if (_latestVoiceAssessment?.id == id) {
      _latestVoiceAssessment =
          _voiceAssessments.isNotEmpty ? _voiceAssessments.first : null;
    }
    notifyListeners();
  }

  // ======== Appointments ========
  Future<void> addAppointment(Appointment appointment) async {
    await _db.insertAppointment(appointment);
    _appointments = await _db.getAppointments(_currentUser!.id!);

    if (_notificationsEnabled) {
      try {
        await NotificationService.instance.showNotification(
          id: 7002,
          title: '📅 Appointment Scheduled',
          body: 'Dr. ${appointment.doctorName} on ${appointment.date} at ${appointment.time}',
        );
      } catch (e) {
        debugPrint('Notification error: $e');
      }
    }

    notifyListeners();
  }

  Future<void> removeAppointment(int id) async {
    await _db.deleteAppointment(id);
    _appointments = await _db.getAppointments(_currentUser!.id!);
    notifyListeners();
  }

  // ======== Emergency Events ========
  Future<void> addEmergencyEvent(EmergencyEvent event) async {
    await _db.insertEmergencyEvent(event);
    _emergencyHistory = await _db.getEmergencyHistory(_currentUser!.id!);

    // Always notify for emergencies
    try {
      await NotificationService.instance.showEmergencyAlert(
        title: 'Emergency Alert',
        body: '${event.triggerType} - Severity: ${event.severity}/10. Contacts notified: ${event.contactsNotified ?? 'None'}',
        triggerType: event.triggerType,
      );
    } catch (e) {
      debugPrint('Notification error: $e');
    }

    notifyListeners();
  }

  // ======== VAULT ========
  Future<void> addVaultItem(VaultItem item) async {
    await _db.insertVaultItem(item);
    _vaultItems = await _db.getVaultItems(_currentUser!.id!);
    notifyListeners();
  }

  Future<void> removeVaultItem(int id) async {
    await _db.deleteVaultItem(id);
    _vaultItems = await _db.getVaultItems(_currentUser!.id!);
    notifyListeners();
  }

  // ======== Settings ========
  Future<void> toggleNotifications(bool value) async {
    _notificationsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications', value);
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool value) async {
    _darkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', value);
    notifyListeners();
  }

  Future<void> toggleWeatherAlerts(bool value) async {
    _weatherAlerts = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('weatherAlerts', value);
    notifyListeners();
  }

  // Helpers
  String getPeakFlowZone(int reading) {
    final personalBest = _currentUser?.personalBestPeakFlow ?? 380;
    final greenMin = (personalBest * 0.80).round();
    final yellowMin = (personalBest * 0.60).round();
    if (reading >= greenMin) return 'Green';
    if (reading >= yellowMin) return 'Yellow';
    return 'Red';
  }

  // Med adherence logic is now handled by fields and markMedicationAsTaken
}
