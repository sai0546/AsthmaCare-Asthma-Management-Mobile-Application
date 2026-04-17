class AppConstants {
  // Peak Flow Zones (based on personal best)
  static const double greenZoneMin = 0.80; // 80-100% of personal best
  static const double yellowZoneMin = 0.60; // 60-79% of personal best
  // Below 60% = Red Zone

  // Emergency Thresholds
  static const int severityThreshold = 8;
  static const int peakFlowEmergency = 200;
  static const int breathingRateEmergency = 25;
  static const int emergencyCountdownSeconds = 10;

  // Default Peak Flow Zones
  static const int defaultPersonalBest = 380;
  static const int defaultGreenMin = 320;
  static const int defaultGreenMax = 380;
  static const int defaultYellowMin = 240;
  static const int defaultYellowMax = 319;
  static const int defaultRedMax = 239;

  // Breathing Rate
  static const int normalBreathingMin = 12;
  static const int normalBreathingMax = 20;
  static const int elevatedBreathingMax = 25;

  // Food Risk Levels
  static const String riskSafe = 'Safe';
  static const String riskLow = 'Low';
  static const String riskMedium = 'Medium';
  static const String riskHigh = 'High';

  // Relationships
  static const List<String> relationships = [
    'Spouse',
    'Parent',
    'Sibling',
    'Child',
    'Friend',
    'Doctor',
    'Other',
  ];

  // Medication Types
  static const List<String> medicationTypes = [
    'Rescue',
    'Controller',
    'Combination',
    'Oral',
    'Other',
  ];

  // Medication Frequencies
  static const List<String> frequencies = [
    'As needed',
    'Once daily',
    'Twice daily',
    'Three times daily',
    'Four times daily',
    'Every 4 hours',
    'Every 6 hours',
    'Every 8 hours',
    'Weekly',
  ];
}
