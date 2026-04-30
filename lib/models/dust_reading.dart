import 'air_grade.dart';

class DustReading {
  const DustReading({
    required this.pm10,
    required this.pm25,
    required this.grade,
    required this.stationName,
    required this.locationLabel,
    required this.updatedAt,
  });

  final int pm10;
  final int pm25;
  final AirGrade grade;
  final String stationName;
  final String locationLabel;
  final String updatedAt;
}
