import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../app/firebase_bootstrap.dart';

import '../models/air_grade.dart';
import '../models/dust_reading.dart';
import '../models/monitoring_station.dart';

class CachedDustReading {
  const CachedDustReading({required this.reading, required this.cachedAt});

  final DustReading reading;
  final DateTime cachedAt;

  bool isFreshAt(DateTime now) {
    if (!reading.pm10Valid || !reading.pm25Valid) {
      final confirmedAt = reading.backendConfirmedAt;
      if (confirmedAt == null) {
        return false;
      }

      return !confirmedAt.isBefore(
        AirQualityCacheStore.currentRefreshSlot(now),
      );
    }

    final measuredAt = AirQualityCacheStore.parseAirKoreaDataTime(
      reading.dataTime,
    );
    if (measuredAt == null) {
      return false;
    }

    return !measuredAt.isBefore(
      AirQualityCacheStore.currentMeasurementSlot(now),
    );
  }
}

class CachedStations {
  const CachedStations({required this.stations, required this.cachedAt});

  final List<MonitoringStation> stations;
  final DateTime cachedAt;
}

class AirQualityCacheStore {
  const AirQualityCacheStore();

  static const _lastReadingKey = useFirebaseEmulators
      ? 'dustk.local.lastReading'
      : 'dustk.lastReading';
  static const _stationsKey = useFirebaseEmulators
      ? 'dustk.local.stationsCache'
      : 'dustk.stationsCache';
  static const refreshMinute = 16;
  static const stationRefreshHour = 3;

  static DateTime currentMeasurementSlot(DateTime now) {
    final thisHourMeasurement = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
    );

    if (now.minute < refreshMinute) {
      return thisHourMeasurement.subtract(const Duration(hours: 1));
    }

    return thisHourMeasurement;
  }

  static DateTime currentRefreshSlot(DateTime now) {
    final thisHourRefresh = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      refreshMinute,
    );

    if (now.isBefore(thisHourRefresh)) {
      return thisHourRefresh.subtract(const Duration(hours: 1));
    }

    return thisHourRefresh;
  }

  static DateTime? parseAirKoreaDataTime(String? value) {
    if (value == null) {
      return null;
    }

    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})\s+(\d{2}):(\d{2})$',
    ).firstMatch(value.trim());
    if (match == null) {
      return null;
    }

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final date = DateTime(year, month, day);
    if (date.year != year ||
        date.month != month ||
        date.day != day ||
        hour > 24 ||
        minute > 59 ||
        (hour == 24 && minute != 0)) {
      return null;
    }

    return DateTime(year, month, day, hour, minute);
  }

  static DateTime currentStationRefreshSlot(DateTime now) {
    final todaySlot = DateTime(
      now.year,
      now.month,
      now.day,
      stationRefreshHour,
    );

    if (now.isBefore(todaySlot)) {
      return todaySlot.subtract(const Duration(days: 1));
    }

    return todaySlot;
  }

  Future<CachedDustReading?> loadLastReading() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_lastReadingKey);
      if (raw == null) {
        return null;
      }
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return CachedDustReading(
        reading: _readingFromJson(_map(json['reading'])),
        cachedAt: DateTime.parse(_stringValue(json['cachedAt'])!),
      );
    } catch (_) {
      await prefs.remove(_lastReadingKey);
      return null;
    }
  }

  Future<void> saveLastReading(
    DustReading reading, {
    DateTime? cachedAt,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'cachedAt': (cachedAt ?? DateTime.now()).toIso8601String(),
      'reading': _readingToJson(reading),
    };

    try {
      if (!await prefs.setString(_lastReadingKey, jsonEncode(payload))) {
        throw StateError('Could not save the last observation.');
      }
    } catch (_) {
      // SharedPreferences updates its memory cache before the platform write.
      await prefs.reload();
      rethrow;
    }
  }

  Future<void> clearLastReading() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastReadingKey);
  }

  Future<CachedStations?> loadStations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_stationsKey);
    if (raw == null) {
      return null;
    }

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final cachedAt = DateTime.parse(_stringValue(json['cachedAt'])!);
      final stationsJson = _list(json['stations']);
      final stations = stationsJson
          .map(_stationFromJson)
          .whereType<MonitoringStation>()
          .toList(growable: false);

      if (stations.isEmpty) {
        return null;
      }

      return CachedStations(stations: stations, cachedAt: cachedAt);
    } catch (_) {
      await prefs.remove(_stationsKey);
      return null;
    }
  }

  Future<void> saveStations(
    List<MonitoringStation> stations, {
    DateTime? cachedAt,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final storedAt = cachedAt ?? DateTime.now();
    final payload = {
      'cachedAt': storedAt.toIso8601String(),
      'stations': [
        for (final station in stations)
          {..._stationToJson(station), 'cachedAt': storedAt.toIso8601String()},
      ],
    };

    await prefs.setString(_stationsKey, jsonEncode(payload));
  }

  Future<void> clearStations() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_stationsKey);
  }

  Map<String, dynamic> _readingToJson(DustReading reading) {
    return {
      'stationCode': reading.stationCode,
      'stationName': reading.stationName,
      'locationLabel': reading.locationLabel,
      'pm10': reading.pm10,
      'pm25': reading.pm25,
      'pm10Valid': reading.pm10Valid,
      'pm25Valid': reading.pm25Valid,
      'pm10Status': reading.pm10Status,
      'pm25Status': reading.pm25Status,
      'grade': reading.grade.name,
      'updatedAt': reading.updatedAt,
      'dataTime': reading.dataTime,
      'backendConfirmedAt': reading.backendConfirmedAt?.toIso8601String(),
    };
  }

  DustReading _readingFromJson(Map<String, dynamic> json) {
    final stationCode = _stringValue(json['stationCode']);
    final pm10 = _intValue(json['pm10']);
    final pm25 = _intValue(json['pm25']);
    if (stationCode == null || pm10 == null || pm25 == null) {
      throw const FormatException('Invalid cached observation.');
    }

    return DustReading(
      stationCode: stationCode,
      stationName: _stringValue(json['stationName']) ?? 'UNKNOWN STATION',
      locationLabel: _stringValue(json['locationLabel']) ?? 'UNKNOWN AREA',
      pm10: pm10,
      pm25: pm25,
      pm10Valid: _validityFlag(json, 'pm10Valid'),
      pm25Valid: _validityFlag(json, 'pm25Valid'),
      pm10Status: _stringValue(json['pm10Status']) ?? 'ok',
      pm25Status: _stringValue(json['pm25Status']) ?? 'ok',
      grade: _airGradeValue(json['grade']),
      updatedAt: _stringValue(json['updatedAt']) ?? 'CACHE',
      dataTime: _stringValue(json['dataTime']),
      backendConfirmedAt: _dateTimeValue(json['backendConfirmedAt']),
    );
  }

  Map<String, dynamic> _stationToJson(MonitoringStation station) {
    return {
      'stationCode': station.stationCode,
      'stationName': station.stationName,
      'latitude': station.latitude,
      'longitude': station.longitude,
    };
  }

  MonitoringStation? _stationFromJson(Object? value) {
    final json = _map(value);
    final latitude = _doubleValue(json['latitude']);
    final longitude = _doubleValue(json['longitude']);
    final stationCode = _stringValue(json['stationCode']);
    final stationName = _stringValue(json['stationName']);

    if (latitude == null ||
        longitude == null ||
        stationCode == null ||
        stationName == null) {
      return null;
    }

    return MonitoringStation(
      stationCode: stationCode,
      stationName: stationName,
      latitude: latitude,
      longitude: longitude,
    );
  }

  AirGrade _airGradeValue(Object? value) {
    final name = _stringValue(value);
    return AirGrade.values.firstWhere(
      (grade) => grade.name == name,
      orElse: () => AirGrade.normal,
    );
  }

  Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return const {};
  }

  List<Object?> _list(Object? value) {
    if (value is List) {
      return value.cast<Object?>();
    }

    return const [];
  }

  int? _intValue(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is String) {
      value = int.tryParse(value) ?? double.tryParse(value);
    }
    return value is num && value.isFinite ? value.round() : null;
  }

  double? _doubleValue(Object? value) {
    if (value is double) {
      return value;
    }
    if (value is int) {
      return value.toDouble();
    }
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }

    return null;
  }

  bool _validityFlag(Map<String, dynamic> json, String key) {
    return json.containsKey(key) ? json[key] as bool : true;
  }

  String? _stringValue(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  DateTime? _dateTimeValue(Object? value) {
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }
}
