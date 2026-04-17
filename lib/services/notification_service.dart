import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    tz.initializeTimeZones();
    _initialized = true;
  }

  void _onNotificationTap(NotificationResponse response) {
    // Handle notification tap
    debugPrint('Notification tapped: ${response.payload}');
  }

  // ======== MEDICATION REMINDERS ========

  Future<void> showMedicationReminder({
    required int id,
    required String medicationName,
    required String dosage,
    required String time,
  }) async {
    await _plugin.show(
      id,
      '💊 Medication Reminder',
      'Time to take $medicationName ($dosage) - Scheduled: $time',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medication_reminders',
          'Medication Reminders',
          channelDescription: 'Reminders to take your asthma medications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF34C759),
          enableVibration: true,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'medication_$id',
    );
  }

  // ======== PEAK FLOW REMINDERS ========

  Future<void> showPeakFlowReminder() async {
    await _plugin.show(
      1000,
      '🫁 Peak Flow Check',
      'Time to record your peak flow reading for today.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'peak_flow_reminders',
          'Peak Flow Reminders',
          channelDescription: 'Daily peak flow measurement reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF2563EB),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'peak_flow',
    );
  }

  // ======== EMERGENCY ALERTS ========

  Future<void> showEmergencyAlert({
    required String title,
    required String body,
    required String triggerType,
  }) async {
    await _plugin.show(
      2000,
      '🆘 $title',
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'emergency_alerts',
          'Emergency Alerts',
          channelDescription: 'Critical asthma emergency alerts',
          importance: Importance.max,
          priority: Priority.max,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFFEF4444),
          enableVibration: true,
          playSound: true,
          fullScreenIntent: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.critical,
        ),
      ),
      payload: 'emergency_$triggerType',
    );
  }

  // ======== HIGH SEVERITY ALERT ========

  Future<void> showSeverityAlert({
    required int severity,
    required String source,
  }) async {
    await _plugin.show(
      3000,
      '⚠️ High Severity Detected',
      'Severity $severity/10 detected from $source. Your emergency contact has been notified.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'severity_alerts',
          'Severity Alerts',
          channelDescription: 'High severity asthma alerts',
          importance: Importance.max,
          priority: Priority.max,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFFF59E0B),
          enableVibration: true,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'severity_$severity',
    );
  }

  // ======== FOOD SAFETY ALERT ========

  Future<void> showFoodAlert({
    required String foodName,
    required String riskLevel,
  }) async {
    await _plugin.show(
      4000,
      '🍽️ Food Alert: $foodName',
      'This food has a $riskLevel risk for asthma. Check the app for safer alternatives.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'food_alerts',
          'Food Safety Alerts',
          channelDescription: 'Food safety alerts for asthma triggers',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFFF59E0B),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'food_$foodName',
    );
  }

  // ======== BREATHING CHECK ALERT ========

  Future<void> showBreathingAlert({
    required int breathingRate,
    required String status,
  }) async {
    await _plugin.show(
      5000,
      '🫁 Breathing Check: $status',
      'Breathing rate: $breathingRate/min. ${status == 'High Risk' ? 'Seek immediate help!' : 'Monitor closely.'}',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'breathing_alerts',
          'Breathing Alerts',
          channelDescription: 'Breathing check result alerts',
          importance: status == 'High Risk' ? Importance.max : Importance.high,
          priority: status == 'High Risk' ? Priority.max : Priority.high,
          icon: '@mipmap/ic_launcher',
          color: status == 'High Risk' ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
          enableVibration: true,
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'breathing_$breathingRate',
    );
  }

  // ======== WEATHER ALERTS ========

  Future<void> showWeatherAlert({
    required String condition,
    required String advice,
  }) async {
    await _plugin.show(
      6000,
      '🌤️ Air Quality Alert',
      '$condition - $advice',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'weather_alerts',
          'Weather & Air Quality',
          channelDescription: 'Weather and air quality alerts',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF2563EB),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: 'weather',
    );
  }

  // ======== APPOINTMENT REMINDERS ========

  Future<void> scheduleAppointmentReminders({
    required int id,
    required String doctorName,
    required DateTime scheduledDateTime,
  }) async {
    final alertOffsets = [30, 15, 10]; // Minutes before
    
    for (var offset in alertOffsets) {
      final alertTime = scheduledDateTime.subtract(Duration(minutes: offset));
      if (alertTime.isAfter(DateTime.now())) {
        await _plugin.zonedSchedule(
          id + offset, // Unique ID for each offset reminder
          '📅 Upcoming Visit: Dr. $doctorName',
          'Your appointment is in $offset minutes.',
          tz.TZDateTime.from(alertTime, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'appointment_reminders',
              'Appointment Reminders',
              channelDescription: 'Reminders for your medical appointments',
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
              color: Color(0xFF10B981),
              enableVibration: true,
              playSound: true,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'appointment_$id',
        );
      }
    }
  }

  // ======== GENERAL NOTIFICATION ========

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'general',
          'General Notifications',
          channelDescription: 'General app notifications',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF34C759),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  // ======== CANCEL ========

  Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
