import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/air_grade.dart';
import '../models/dust_reading.dart';

class AirQualityRepository {
  AirQualityRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const fixedStationCode = '111301';

  final FirebaseFirestore _firestore;

  Stream<DustReading> watchFixedStation() {
    return _firestore
        .collection('airQualityLatest')
        .doc(fixedStationCode)
        .snapshots(includeMetadataChanges: true)
        .map(_readingFromSnapshot);
  }

  Future<DustReading> fetchFixedStation() async {
    final snapshot = await _firestore
        .collection('airQualityLatest')
        .doc(fixedStationCode)
        .get();

    return _readingFromSnapshot(snapshot);
  }

  DustReading _readingFromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (snapshot.metadata.isFromCache) {
      throw StateError('Air quality data is from offline cache.');
    }
    if (data == null) {
      throw StateError('Missing air quality document: ${snapshot.id}');
    }

    final pollutants = _map(data['pollutants']);
    final pm10 = _map(pollutants['pm10']);
    final pm25 = _map(pollutants['pm25']);
    final pm10Value = _intValue(pm10['value']);
    final pm25Value = _intValue(pm25['value']);
    final pm10Valid = _isOkStatus(pm10['status']);
    final pm25Valid = _isOkStatus(pm25['status']);
    final grade = pm10Valid && pm25Valid
        ? _gradeFromPollutants(pm10, pm25, pm10Value, pm25Value)
        : AirGrade.sensorError;

    return DustReading(
      pm10: pm10Value,
      pm25: pm25Value,
      pm10Valid: pm10Valid,
      pm25Valid: pm25Valid,
      grade: grade,
      stationName: _stringValue(data['stationName']) ?? 'UNKNOWN STATION',
      locationLabel: _stringValue(data['sidoName']) ?? 'UNKNOWN AREA',
      updatedAt: _currentTimeText(),
    );
  }

  bool _isOkStatus(Object? value) {
    final status = _stringValue(value);
    return status == null || status.toLowerCase() == 'ok';
  }

  AirGrade _gradeFromPollutants(
    Map<String, dynamic> pm10,
    Map<String, dynamic> pm25,
    int pm10Value,
    int pm25Value,
  ) {
    final pm10Grade = _intValue(pm10['grade1h'] ?? pm10['grade']);
    final pm25Grade = _intValue(pm25['grade1h'] ?? pm25['grade']);
    final apiGrade = pm10Grade > pm25Grade ? pm10Grade : pm25Grade;

    if (apiGrade >= 1 && apiGrade <= 4) {
      return AirGrade.values[apiGrade - 1];
    }

    return _fallbackGrade(pm10Value, pm25Value);
  }

  AirGrade _fallbackGrade(int pm10, int pm25) {
    if (pm10 > 150 || pm25 > 75) {
      return AirGrade.critical;
    }
    if (pm10 > 80 || pm25 > 35) {
      return AirGrade.bad;
    }
    if (pm10 > 30 || pm25 > 15) {
      return AirGrade.normal;
    }
    return AirGrade.clear;
  }

  Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    return const {};
  }

  int _intValue(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is double) {
      return value.round();
    }
    if (value is num) {
      return value.round();
    }
    if (value is String) {
      return int.tryParse(value) ?? double.tryParse(value)?.round() ?? 0;
    }

    return 0;
  }

  String? _stringValue(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  String _currentTimeText() {
    final now = DateTime.now();
    final year = now.year.toString().padLeft(4, '0');
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');

    return '$year-$month-$day $hour:$minute';
  }
}
