import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// AQI category thresholds follow the US EPA AQI scale.
class AqiData {
  final int aqi;
  final String category;
  final String locationName;
  final double lat;
  final double lon;
  final bool isHigh; // true when AQI > 150 (Unhealthy)

  const AqiData({
    required this.aqi,
    required this.category,
    required this.locationName,
    required this.lat,
    required this.lon,
    required this.isHigh,
  });

  Map<String, dynamic> toJson() => {
    'aqi': aqi,
    'category': category,
    'locationName': locationName,
    'lat': lat,
    'lon': lon,
    'isHigh': isHigh,
  };

  factory AqiData.fromJson(Map<String, dynamic> json) => AqiData(
    aqi: json['aqi'] as int,
    category: json['category'] as String,
    locationName: json['locationName'] as String,
    lat: (json['lat'] as num).toDouble(),
    lon: (json['lon'] as num).toDouble(),
    isHigh: json['isHigh'] as bool,
  );

  Color get color {
    if (aqi <= 50) return const Color(0xFF00E400);   // Good - green
    if (aqi <= 100) return const Color(0xFFFFFF00);  // Moderate - yellow
    if (aqi <= 150) return const Color(0xFFFF7E00);  // Unhealthy for sensitive
    if (aqi <= 200) return const Color(0xFFFF0000);  // Unhealthy - red
    if (aqi <= 300) return const Color(0xFF8F3F97);  // Very Unhealthy - purple
    return const Color(0xFF7E0023);                  // Hazardous - maroon
  }

  static String categoryFromAqi(int aqi) {
    if (aqi <= 50) return 'Good';
    if (aqi <= 100) return 'Moderate';
    if (aqi <= 150) return 'Unhealthy for Sensitive';
    if (aqi <= 200) return 'Unhealthy';
    if (aqi <= 300) return 'Very Unhealthy';
    return 'Hazardous';
  }
}

class AqiService extends ChangeNotifier {
  static final AqiService _instance = AqiService._();
  static AqiService get instance => _instance;
  AqiService._() {
    _loadCachedAqi();
  }

  Future<void> _loadCachedAqi() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString('cached_aqi');
      if (data != null) {
        _currentAqi = AqiData.fromJson(jsonDecode(data));
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveAqi(AqiData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cached_aqi', jsonEncode(data.toJson()));
  }

  AqiData? _currentAqi;
  bool _isLoading = false;
  String? _error;
  bool _permissionDenied = false;

  AqiData? get currentAqi => _currentAqi;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get permissionDenied => _permissionDenied;

  /// Request permission and then fetch live AQI.
  Future<void> fetchAqi() async {
    _isLoading = true;
    _error = null;
    _permissionDenied = false;
    notifyListeners();

    try {
      // 1. Check / request location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _permissionDenied = true;
        _error = 'Location permission denied';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // 2. Get current position
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );

      // 3. Fetch AQI from Open-Meteo Air Quality API (free, no key needed)
      final url = Uri.parse(
        'https://air-quality-api.open-meteo.com/v1/air-quality'
        '?latitude=${position.latitude}&longitude=${position.longitude}'
        '&current=us_aqi,pm10,pm2_5'
        '&timezone=auto',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final current = data['current'] as Map<String, dynamic>;
        final aqiRaw = (current['us_aqi'] as num?)?.toInt() ?? 0;

        // 4. Reverse-geocode city name from Open-Meteo nominatim (free)
        String locationName = await _reverseGeocode(
          position.latitude,
          position.longitude,
        );

        final aqiData = AqiData(
          aqi: aqiRaw,
          category: AqiData.categoryFromAqi(aqiRaw),
          locationName: locationName,
          lat: position.latitude,
          lon: position.longitude,
          isHigh: aqiRaw > 150,
        );

        _currentAqi = aqiData;
        _saveAqi(aqiData);
        _error = null;
      } else {
        _error = 'AQI fetch failed (${response.statusCode})';
      }
    } catch (e) {
      _error = 'Could not get AQI: $e';
      debugPrint('[AqiService] Error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String> _reverseGeocode(double lat, double lon) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=$lat&lon=$lon&format=json',
      );
      final response = await http.get(url, headers: {
        'User-Agent': 'AsthmaCareApp/2.5',
      }).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;
        final city = address?['city'] ??
            address?['town'] ??
            address?['village'] ??
            address?['county'] ??
            'Your Location';
        return city.toString();
      }
    } catch (_) {}
    return 'Your Location';
  }
}
