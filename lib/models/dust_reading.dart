import 'air_grade.dart';

class DustReading {
  const DustReading({
    this.stationCode = '',
    required this.pm10,
    required this.pm25,
    this.pm10Valid = true,
    this.pm25Valid = true,
    required this.grade,
    required this.stationName,
    required this.locationLabel,
    required this.updatedAt,
    this.dataTime,
  });

  final String stationCode;
  final int pm10;
  final int pm25;
  final bool pm10Valid;
  final bool pm25Valid;
  final AirGrade grade;
  final String stationName;
  final String locationLabel;
  final String updatedAt;
  final String? dataTime;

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
      grade: grade ?? this.grade,
      stationName: stationName,
      locationLabel: locationLabel,
      updatedAt: updatedAt,
      dataTime: dataTime,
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
}
