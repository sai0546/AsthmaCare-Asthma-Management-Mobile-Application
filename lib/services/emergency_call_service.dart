import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';

class EmergencyCallService {
  EmergencyCallService._();
  static final EmergencyCallService instance = EmergencyCallService._();

  /// Check if CALL_PHONE permission is already granted
  Future<bool> hasCallPermission() async {
    final status = await Permission.phone.status;
    return status.isGranted;
  }

  /// Request CALL_PHONE permission. Returns true if granted.
  Future<bool> requestCallPermission() async {
    final status = await Permission.phone.request();
    return status.isGranted;
  }

  /// Directly initiate a phone call without opening the dialer.
  /// Requires CALL_PHONE permission to be granted first.
  Future<bool> makeDirectCall(String phoneNumber) async {
    // Sanitise — strip spaces, dashes, brackets
    final cleaned = phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.isEmpty) return false;

    final bool granted = await hasCallPermission();
    if (!granted) {
      debugPrint('EmergencyCallService: CALL_PHONE permission not granted');
      return false;
    }

    try {
      final bool? res = await FlutterPhoneDirectCaller.callNumber(cleaned);
      return res ?? false;
    } catch (e) {
      debugPrint('EmergencyCallService: Failed to dial — $e');
      final uri = Uri.parse('tel:$cleaned');
      return await launchUrl(uri);
    }
  }

  /// Opens the app settings so the user can manually grant permission
  Future<void> openSettings() async {
    await openAppSettings();
  }
}
