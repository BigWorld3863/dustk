import 'air_grade.dart';

class DustReading {
  const DustReading({
    this.stationCode = '',
    required this.pm10,
    required this.pm25,
    this.pm10Valid = true,
    this.pm25Valid = true,
    this.pm10Status = 'ok',
    this.pm25Status = 'ok',
    required this.grade,
    required this.stationName,
    required this.locationLabel,
    required this.updatedAt,
    this.dataTime,
    this.backendConfirmedAt,
  });

  final String stationCode;
  final int pm10;
  final int pm25;
  final bool pm10Valid;
  final bool pm25Valid;
  final String pm10Status;
  final String pm25Status;
  final AirGrade grade;
  final String stationName;
  final String locationLabel;
  final String updatedAt;
  final String? dataTime;
  final DateTime? backendConfirmedAt;

  String get sensorStateLabel {
    if (grade != AirGrade.sensorError) {
      return grade.stateLabel;
    }

    return _statusLabel(_dominantErrorStatus());
  }

  String get displayUpdatedAt {
    final rawDataTime = dataTime?.trim();
    if (rawDataTime == null || rawDataTime.isEmpty) {
      return updatedAt;
    }

    return _normalizeMidnightDataTime(rawDataTime);
  }

  DustReading copyWith({AirGrade? grade}) {
    return DustReading(
      stationCode: stationCode,
      pm10: pm10,
      pm25: pm25,
      pm10Valid: pm10Valid,
      pm25Valid: pm25Valid,
      pm10Status: pm10Status,
      pm25Status: pm25Status,
      grade: grade ?? this.grade,
      stationName: stationName,
      locationLabel: locationLabel,
      updatedAt: updatedAt,
      dataTime: dataTime,
      backendConfirmedAt: backendConfirmedAt,
    );
  }

  static String _normalizeMidnightDataTime(String value) {
    if (value.length != 16 || !value.endsWith(' 24:00')) {
      return value;
    }

    final date = DateTime.tryParse(value.substring(0, 10));
    if (date == null) {
      return value;
    }

    return '${date.add(const Duration(days: 1)).toIso8601String().substring(0, 10)} 00:00';
  }

  String _dominantErrorStatus() {
    final statuses = [
      if (pm10Status != 'ok') pm10Status,
      if (pm25Status != 'ok') pm25Status,
    ];
    if (statuses.isEmpty) {
      return 'unknown';
    }

    const priority = [
      'missing',
      'stale',
      'network_error',
      'maintenance',
      'device_check',
      'invalid',
      'unknown',
    ];

    for (final status in priority) {
      if (statuses.contains(status)) {
        return status;
      }
    }

    return statuses.first;
  }

  static String _statusLabel(String status) => switch (status) {
    'missing' => '측정소 누락',
    'stale' => '갱신지연',
    'network_error' => '통신장애',
    'maintenance' => '점검및교정',
    'device_check' => '장비점검',
    'invalid' => '자료이상',
    _ => '상태불명',
  };
}
