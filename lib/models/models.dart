class User {
  final int? id;
  final String name;
  final String email;
  final String password;
  final int age;
  final int? diagnosisYear;
  final int personalBestPeakFlow;
  final String? createdAt;

  User({
    this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.age,
    this.diagnosisYear,
    this.personalBestPeakFlow = 380,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'email': email,
    'password': password,
    'age': age,
    'diagnosis_year': diagnosisYear,
    'personal_best_peak_flow': personalBestPeakFlow,
    'created_at': createdAt ?? DateTime.now().toIso8601String(),
  };

  factory User.fromMap(Map<String, dynamic> map) => User(
    id: map['id'] as int?,
    name: map['name'] as String,
    email: map['email'] as String,
    password: map['password'] as String,
    age: map['age'] as int,
    diagnosisYear: map['diagnosis_year'] as int?,
    personalBestPeakFlow: map['personal_best_peak_flow'] as int? ?? 380,
    createdAt: map['created_at'] as String?,
  );

  User copyWith({
    int? id,
    String? name,
    String? email,
    String? password,
    int? age,
    int? diagnosisYear,
    int? personalBestPeakFlow,
    String? createdAt,
  }) => User(
    id: id ?? this.id,
    name: name ?? this.name,
    email: email ?? this.email,
    password: password ?? this.password,
    age: age ?? this.age,
    diagnosisYear: diagnosisYear ?? this.diagnosisYear,
    personalBestPeakFlow: personalBestPeakFlow ?? this.personalBestPeakFlow,
    createdAt: createdAt ?? this.createdAt,
  );
}

class EmergencyContact {
  final int? id;
  final int userId;
  final String name;
  final String relationship;
  final String phone;
  final bool isPrimary;
  final bool autoAlert;

  EmergencyContact({
    this.id,
    required this.userId,
    required this.name,
    required this.relationship,
    required this.phone,
    this.isPrimary = true,
    this.autoAlert = true,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'relationship': relationship,
    'phone': phone,
    'is_primary': isPrimary ? 1 : 0,
    'auto_alert': autoAlert ? 1 : 0,
  };

  factory EmergencyContact.fromMap(Map<String, dynamic> map) => EmergencyContact(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    name: map['name'] as String,
    relationship: map['relationship'] as String,
    phone: map['phone'] as String,
    isPrimary: (map['is_primary'] as int?) == 1,
    autoAlert: (map['auto_alert'] as int?) == 1,
  );
}

class Symptom {
  final int? id;
  final int userId;
  final String date;
  final bool cough;
  final bool wheezing;
  final bool shortnessBreath;
  final bool chestTightness;
  final int severity;
  final bool triggerExercise;
  final bool triggerCold;
  final bool triggerPollen;
  final bool triggerDust;
  final bool triggerSmoke;
  final bool triggerStress;
  final bool triggerFood;
  final String? notes;

  Symptom({
    this.id,
    required this.userId,
    required this.date,
    this.cough = false,
    this.wheezing = false,
    this.shortnessBreath = false,
    this.chestTightness = false,
    required this.severity,
    this.triggerExercise = false,
    this.triggerCold = false,
    this.triggerPollen = false,
    this.triggerDust = false,
    this.triggerSmoke = false,
    this.triggerStress = false,
    this.triggerFood = false,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'date': date,
    'cough': cough ? 1 : 0,
    'wheezing': wheezing ? 1 : 0,
    'shortness_breath': shortnessBreath ? 1 : 0,
    'chest_tightness': chestTightness ? 1 : 0,
    'severity': severity,
    'trigger_exercise': triggerExercise ? 1 : 0,
    'trigger_cold': triggerCold ? 1 : 0,
    'trigger_pollen': triggerPollen ? 1 : 0,
    'trigger_dust': triggerDust ? 1 : 0,
    'trigger_smoke': triggerSmoke ? 1 : 0,
    'trigger_stress': triggerStress ? 1 : 0,
    'trigger_food': triggerFood ? 1 : 0,
    'notes': notes,
  };

  factory Symptom.fromMap(Map<String, dynamic> map) => Symptom(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    date: map['date'] as String,
    cough: (map['cough'] as int?) == 1,
    wheezing: (map['wheezing'] as int?) == 1,
    shortnessBreath: (map['shortness_breath'] as int?) == 1,
    chestTightness: (map['chest_tightness'] as int?) == 1,
    severity: map['severity'] as int,
    triggerExercise: (map['trigger_exercise'] as int?) == 1,
    triggerCold: (map['trigger_cold'] as int?) == 1,
    triggerPollen: (map['trigger_pollen'] as int?) == 1,
    triggerDust: (map['trigger_dust'] as int?) == 1,
    triggerSmoke: (map['trigger_smoke'] as int?) == 1,
    triggerStress: (map['trigger_stress'] as int?) == 1,
    triggerFood: (map['trigger_food'] as int?) == 1,
    notes: map['notes'] as String?,
  );

  String get symptomsList {
    final list = <String>[];
    if (cough) list.add('Cough');
    if (wheezing) list.add('Wheeze');
    if (shortnessBreath) list.add('Shortness');
    if (chestTightness) list.add('Tightness');
    if (list.isEmpty) list.add('No Symptoms');
    return list.join(', ');
  }

  String get triggersList {
    final list = <String>[];
    if (triggerPollen) list.add('Pollen');
    if (triggerExercise) list.add('Exercise');
    if (triggerCold) list.add('Cold');
    if (triggerStress) list.add('Stress');
    if (triggerFood) list.add('Food');
    if (triggerSmoke) list.add('Smoke');
    if (triggerDust) list.add('Dust');
    return list.join(', ');
  }
}

class Medication {
  final int? id;
  final int userId;
  final String name;
  final String type;
  final String dosage;
  final String frequency;
  final int remainingPuffs;
  final String? refillDate;
  final String? expiryDate;
  final bool remindersEnabled;

  Medication({
    this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.dosage,
    required this.frequency,
    this.remainingPuffs = 200,
    this.refillDate,
    this.expiryDate,
    this.remindersEnabled = true,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'type': type,
    'dosage': dosage,
    'frequency': frequency,
    'remaining_puffs': remainingPuffs,
    'refill_date': refillDate,
    'expiry_date': expiryDate,
    'reminders_enabled': remindersEnabled ? 1 : 0,
  };

  factory Medication.fromMap(Map<String, dynamic> map) => Medication(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    name: map['name'] as String,
    type: map['type'] as String,
    dosage: map['dosage'] as String,
    frequency: map['frequency'] as String,
    remainingPuffs: map['remaining_puffs'] as int? ?? 200,
    refillDate: map['refill_date'] as String?,
    expiryDate: map['expiry_date'] as String?,
    remindersEnabled: (map['reminders_enabled'] as int?) == 1,
  );
}

class MedicationLog {
  final int? id;
  final int medicationId;
  final String scheduledTime;
  final String? takenTime;
  final bool taken;

  MedicationLog({
    this.id,
    required this.medicationId,
    required this.scheduledTime,
    this.takenTime,
    this.taken = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'medication_id': medicationId,
    'scheduled_time': scheduledTime,
    'taken_time': takenTime,
    'taken': taken ? 1 : 0,
  };

  factory MedicationLog.fromMap(Map<String, dynamic> map) => MedicationLog(
    id: map['id'] as int?,
    medicationId: map['medication_id'] as int,
    scheduledTime: map['scheduled_time'] as String,
    takenTime: map['taken_time'] as String?,
    taken: (map['taken'] as int?) == 1,
  );
}

class PeakFlow {
  final int? id;
  final int userId;
  final String date;
  final int reading;
  final String zone;
  final String? notes;

  PeakFlow({
    this.id,
    required this.userId,
    required this.date,
    required this.reading,
    required this.zone,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'date': date,
    'reading': reading,
    'zone': zone,
    'notes': notes,
  };

  factory PeakFlow.fromMap(Map<String, dynamic> map) => PeakFlow(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    date: map['date'] as String,
    reading: map['reading'] as int,
    zone: map['zone'] as String,
    notes: map['notes'] as String?,
  );
}

class FoodLog {
  final int? id;
  final int userId;
  final String date;
  final String foodName;
  final String riskLevel;
  final bool triggeredSymptoms;
  final String? notes;

  FoodLog({
    this.id,
    required this.userId,
    required this.date,
    required this.foodName,
    required this.riskLevel,
    this.triggeredSymptoms = false,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'date': date,
    'food_name': foodName,
    'risk_level': riskLevel,
    'triggered_symptoms': triggeredSymptoms ? 1 : 0,
    'notes': notes,
  };

  factory FoodLog.fromMap(Map<String, dynamic> map) => FoodLog(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    date: map['date'] as String,
    foodName: map['food_name'] as String,
    riskLevel: map['risk_level'] as String,
    triggeredSymptoms: (map['triggered_symptoms'] as int?) == 1,
    notes: map['notes'] as String?,
  );
}

class VoiceAssessment {
  final int? id;
  final int userId;
  final String date;
  final int breathingRate;
  final int severityScore;
  final String status;

  VoiceAssessment({
    this.id,
    required this.userId,
    required this.date,
    required this.breathingRate,
    required this.severityScore,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'date': date,
    'breathing_rate': breathingRate,
    'severity_score': severityScore,
    'status': status,
  };

  factory VoiceAssessment.fromMap(Map<String, dynamic> map) => VoiceAssessment(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    date: map['date'] as String,
    breathingRate: map['breathing_rate'] as int,
    severityScore: map['severity_score'] as int,
    status: map['status'] as String,
  );
}

class Appointment {
  final int? id;
  final int userId;
  final String doctorName;
  final String date;
  final String time;
  final String? specialty;
  final String? doctorPhone;
  final String? notes;
  final bool reminder;

  Appointment({
    this.id,
    required this.userId,
    required this.doctorName,
    required this.date,
    required this.time,
    this.specialty,
    this.doctorPhone,
    this.notes,
    this.reminder = true,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'doctor_name': doctorName,
    'date': date,
    'time': time,
    'specialty': specialty,
    'doctor_phone': doctorPhone,
    'notes': notes,
    'reminder': reminder ? 1 : 0,
  };

  factory Appointment.fromMap(Map<String, dynamic> map) => Appointment(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    doctorName: map['doctor_name'] as String,
    date: map['date'] as String,
    time: map['time'] as String,
    specialty: map['specialty'] as String?,
    doctorPhone: map['doctor_phone'] as String?,
    notes: map['notes'] as String?,
    reminder: (map['reminder'] as int?) == 1,
  );
}

class EmergencyEvent {
  final int? id;
  final int userId;
  final String date;
  final String triggerType;
  final int severity;
  final String actionTaken;
  final String? contactsNotified;
  final String? locationSent;

  EmergencyEvent({
    this.id,
    required this.userId,
    required this.date,
    required this.triggerType,
    required this.severity,
    required this.actionTaken,
    this.contactsNotified,
    this.locationSent,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'date': date,
    'trigger_type': triggerType,
    'severity': severity,
    'action_taken': actionTaken,
    'contacts_notified': contactsNotified,
    'location_sent': locationSent,
  };

  factory EmergencyEvent.fromMap(Map<String, dynamic> map) => EmergencyEvent(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    date: map['date'] as String,
    triggerType: map['trigger_type'] as String,
    severity: map['severity'] as int,
    actionTaken: map['action_taken'] as String,
    contactsNotified: map['contacts_notified'] as String?,
    locationSent: map['location_sent'] as String?,
  );
}

class VaultItem {
  final int? id;
  final int userId;
  final String fileName;
  final String filePath;
  final String fileType;
  final String addedAt;

  VaultItem({
    this.id,
    required this.userId,
    required this.fileName,
    required this.filePath,
    required this.fileType,
    required this.addedAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'file_name': fileName,
    'file_path': filePath,
    'file_type': fileType,
    'added_at': addedAt,
  };

  factory VaultItem.fromMap(Map<String, dynamic> map) => VaultItem(
    id: map['id'] as int?,
    userId: map['user_id'] as int,
    fileName: map['file_name'] as String,
    filePath: map['file_path'] as String,
    fileType: map['file_type'] as String,
    addedAt: map['added_at'] as String,
  );
}
