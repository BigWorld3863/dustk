import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/air_quality_standard.dart';

class AirQualityStandardStore {
  const AirQualityStandardStore();

  static const _settingsKey = 'dustk.airQualityStandard';

  Future<AirQualityStandardSettings> load() async {
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return const AirQualityStandardSettings();
    }

    final raw = prefs.getString(_settingsKey);
    if (raw == null) {
      return const AirQualityStandardSettings();
    }

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final thresholds = AirQualityThresholds(
        pm10GoodMax: _intValue(json['pm10GoodMax']),
        pm10NormalMax: _intValue(json['pm10NormalMax']),
        pm10BadMax: _intValue(json['pm10BadMax']),
        pm25GoodMax: _intValue(json['pm25GoodMax']),
        pm25NormalMax: _intValue(json['pm25NormalMax']),
        pm25BadMax: _intValue(json['pm25BadMax']),
      );

      if (!thresholds.isValid) {
        throw const FormatException('Invalid air quality thresholds.');
      }

      return AirQualityStandardSettings(
        mode: json['mode'] == AirQualityStandardMode.custom.name
            ? AirQualityStandardMode.custom
            : AirQualityStandardMode.korea,
        customThresholds: thresholds,
        useNearbyStationFallback: json['useNearbyStationFallback'] == true,
      );
    } catch (_) {
      await prefs.remove(_settingsKey);
      return const AirQualityStandardSettings();
    }
  }

  Future<void> save(AirQualityStandardSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final thresholds = settings.customThresholds;
    await prefs.setString(
      _settingsKey,
      jsonEncode({
        'mode': settings.mode.name,
        'pm10GoodMax': thresholds.pm10GoodMax,
        'pm10NormalMax': thresholds.pm10NormalMax,
        'pm10BadMax': thresholds.pm10BadMax,
        'pm25GoodMax': thresholds.pm25GoodMax,
        'pm25NormalMax': thresholds.pm25NormalMax,
        'pm25BadMax': thresholds.pm25BadMax,
        'useNearbyStationFallback': settings.useNearbyStationFallback,
      }),
    );
  }

  int _intValue(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    if (value is String) {
      return int.parse(value);
    }
    throw const FormatException('Missing air quality threshold.');
  }
}
