import 'package:cloud_firestore/cloud_firestore.dart';

import '../app/firebase_bootstrap.dart';

import '../models/air_grade.dart';
import '../models/dust_reading.dart';
import 'station_locator.dart';

class AirQualityRepository {
  AirQualityRepository({FirebaseFirestore? firestore, StationLocator? locator})
    : _firestore = firestore ?? applicationFirestore,
      _locator = locator ?? StationLocator(firestore: firestore);

  static const fixedStationCode = '111301';

  final FirebaseFirestore _firestore;
  final StationLocator _locator;

  Stream<DustReading> watchFixedStation() {
    return watchStation(fixedStationCode);
  }

  Future<DustReading> fetchFixedStation() async {
    return fetchStation(fixedStationCode);
  }

  Stream<DustReading> watchStation(String stationCode) {
    return _firestore
        .collection('airQualityLatest')
        .doc(stationCode)
        .snapshots(includeMetadataChanges: true)
        .map(_readingFromSnapshot);
  }

  Future<DustReading> fetchStation(String stationCode) async {
    final snapshot = await _firestore
        .collection('airQualityLatest')
        .doc(stationCode)
        .get(const GetOptions(source: Source.server));

    return _readingFromSnapshot(snapshot);
  }

  Future<DustReading> fetchNearestStation({
    bool preferLastKnownPosition = false,
    bool useNearbyStationFallback = false,
  }) async {
    if (!useNearbyStationFallback) {
      final station = await _locator.findNearestStation(
        preferLastKnownPosition: preferLastKnownPosition,
      );
      return fetchStation(station.stationCode);
    }

    final stations = await _locator.findNearestStations(
      preferLastKnownPosition: preferLastKnownPosition,
      limit: 2,
    );
    final primaryCode = stations.first.stationCode;
    if (stations.length < 2) {
      return fetchStation(primaryCode);
    }

    final secondaryCode = stations[1].stationCode;
    final DustReading primaryReading;
    try {
      primaryReading = await fetchStation(primaryCode);
    } on _AirQualitySnapshotError catch (error) {
      if (!error.isMissing) rethrow;

      final alternative = await _fetchCompleteAlternative(secondaryCode);
      if (alternative == null) rethrow;
      return alternative;
    }

    if (_isCompleteReading(primaryReading)) {
      return primaryReading;
    }

    return await _fetchCompleteAlternative(secondaryCode) ?? primaryReading;
  }

  Future<DustReading> refreshNearestStation({
    String? currentStationCode,
    bool useNearbyStationFallback = false,
  }) async {
    final currentReadingFuture = currentStationCode == null
        ? null
        : fetchStation(currentStationCode);
    // The current lookup can fail before we know whether its result is needed.
    currentReadingFuture?.ignore();
    final nearestReading = await fetchNearestStation(
      useNearbyStationFallback: useNearbyStationFallback,
    );

    if (currentReadingFuture != null &&
        nearestReading.stationCode == currentStationCode) {
      return currentReadingFuture;
    }

    return nearestReading;
  }

  Future<DustReading?> _fetchCompleteAlternative(String stationCode) async {
    try {
      final reading = await fetchStation(stationCode);
      return _isCompleteReading(reading) ? reading : null;
    } on _AirQualitySnapshotError {
      return null;
    } on FirebaseException {
      return null;
    }
  }

  bool _isCompleteReading(DustReading reading) {
    return reading.pm10Valid && reading.pm25Valid;
  }

  DustReading _readingFromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    if (snapshot.metadata.isFromCache) {
      throw _AirQualitySnapshotError.cached();
    }
    final data = snapshot.data();
    if (data == null) {
      throw _AirQualitySnapshotError.missing(snapshot.id);
    }

    final pollutants = _map(data['pollutants']);
    final pm10 = _map(pollutants['pm10']);
    final pm25 = _map(pollutants['pm25']);
    final (pm10Value, pm10Status) = _pollutantReading(pm10);
    final (pm25Value, pm25Status) = _pollutantReading(pm25);
    final pm10Valid = pm10Status == 'ok';
    final pm25Valid = pm25Status == 'ok';
    final grade = pm10Valid && pm25Valid
        ? _gradeFromPollutants(pm10, pm25, pm10Value, pm25Value)
        : AirGrade.sensorError;

    return DustReading(
      stationCode: _stringValue(data['stationCode']) ?? snapshot.id,
      pm10: pm10Value,
      pm25: pm25Value,
      pm10Valid: pm10Valid,
      pm25Valid: pm25Valid,
      pm10Status: pm10Status,
      pm25Status: pm25Status,
      grade: grade,
      stationName: _stringValue(data['stationName']) ?? 'UNKNOWN STATION',
      locationLabel: _stringValue(data['sidoName']) ?? 'UNKNOWN AREA',
      updatedAt: _currentTimeText(),
      dataTime: _stringValue(data['dataTime']),
      backendConfirmedAt: _dateTimeValue(data['confirmedAt']),
    );
  }

  (int value, String status) _pollutantReading(Map<String, dynamic> pollutant) {
    final value = _intValue(pollutant['value']);
    final status = _stringValue(pollutant['status'])?.toLowerCase() ?? 'ok';
    if (value == null && status == 'ok') {
      return (0, 'invalid');
    }

    return (value ?? 0, status);
  }

  AirGrade _gradeFromPollutants(
    Map<String, dynamic> pm10,
    Map<String, dynamic> pm25,
    int pm10Value,
    int pm25Value,
  ) {
    final pm10Grade = _intValue(pm10['grade1h'] ?? pm10['grade']) ?? 0;
    final pm25Grade = _intValue(pm25['grade1h'] ?? pm25['grade']) ?? 0;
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

  int? _intValue(Object? value) {
    final number = value is String ? num.tryParse(value) : value;
    if (number is num && number.isFinite) {
      return number.round();
    }

    return null;
  }

  String? _stringValue(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  DateTime? _dateTimeValue(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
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

class _AirQualitySnapshotError extends StateError {
  _AirQualitySnapshotError.cached()
    : isMissing = false,
      super('Air quality data is from offline cache.');

  _AirQualitySnapshotError.missing(String stationCode)
    : isMissing = true,
      super('Missing air quality document: $stationCode');

  final bool isMissing;
}
