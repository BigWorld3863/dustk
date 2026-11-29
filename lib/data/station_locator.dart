import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../app/firebase_bootstrap.dart';

import '../models/monitoring_station.dart';
import 'air_quality_cache_store.dart';

class StationLocator {
  StationLocator({
    FirebaseFirestore? firestore,
    AirQualityCacheStore cacheStore = const AirQualityCacheStore(),
  }) : _firestore = firestore ?? applicationFirestore,
       _cacheStore = cacheStore;

  final FirebaseFirestore _firestore;
  final AirQualityCacheStore _cacheStore;
  static const _lastKnownPositionMaxAge = Duration(minutes: 30);

  Future<MonitoringStation> findNearestStation({
    bool preferLastKnownPosition = false,
  }) async {
    final stations = await findNearestStations(
      preferLastKnownPosition: preferLastKnownPosition,
      limit: 1,
    );

    if (stations.isEmpty) {
      throw StateError('No monitoring stations available.');
    }

    return stations.first;
  }

  Future<List<MonitoringStation>> findNearestStations({
    bool preferLastKnownPosition = false,
    int limit = 2,
  }) async {
    final positionFuture = _position(preferLastKnownPosition);
    final stationsFuture = _loadStations();
    final position = await positionFuture;
    final stations = await stationsFuture;

    if (stations.isEmpty) {
      throw StateError('No monitoring stations available.');
    }

    final ranked = [
      for (final station in stations)
        _StationDistance(
          station: station,
          meters: _distanceMeters(
            position.latitude,
            position.longitude,
            station.latitude,
            station.longitude,
          ),
        ),
    ]..sort((first, second) => first.meters.compareTo(second.meters));

    return ranked
        .take(limit)
        .map((entry) => entry.station)
        .toList(growable: false);
  }

  Future<Position> _position(bool preferLastKnownPosition) async {
    await _ensureLocationReady();

    if (preferLastKnownPosition) {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && _isRecentPosition(lastKnown)) {
        return lastKnown;
      }
    }

    return _currentPosition();
  }

  bool _isRecentPosition(Position position) {
    final age = DateTime.now().difference(position.timestamp);
    return !age.isNegative && age <= _lastKnownPositionMaxAge;
  }

  Future<Position> _currentPosition() async {
    await _ensureLocationReady();

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 8),
      ),
    );
  }

  Future<void> _ensureLocationReady() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw StateError('Location service is disabled.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError('Location permission is denied.');
    }
  }

  Future<List<MonitoringStation>> _loadStations() async {
    final cached = await _cacheStore.loadStations();
    final now = DateTime.now();
    if (cached != null &&
        !cached.cachedAt.isBefore(
          AirQualityCacheStore.currentStationRefreshSlot(now),
        )) {
      return cached.stations;
    }

    if (cached != null) {
      unawaited(_refreshStationsCache());
      return cached.stations;
    }

    final seedStations = await _loadStationsFromSeed();
    if (seedStations.isNotEmpty) {
      unawaited(_refreshStationsCache());
      return seedStations;
    }

    return _loadStationsFromServerAndSave();
  }

  Future<void> _refreshStationsCache() async {
    try {
      await _loadStationsFromServerAndSave();
    } catch (_) {
      // A stale cache or bundled seed is enough for station lookup fallback.
    }
  }

  Future<List<MonitoringStation>> _loadStationsFromServerAndSave() async {
    final stations = await _loadStationsFromServer();
    await _cacheStore.saveStations(stations);
    return stations;
  }

  Future<List<MonitoringStation>> _loadStationsFromServer() async {
    final snapshot = await _firestore.collection('stations').get();
    if (snapshot.metadata.isFromCache) {
      throw StateError('Station data is from offline cache.');
    }

    return snapshot.docs
        .map(_stationFromSnapshot)
        .whereType<MonitoringStation>()
        .toList(growable: false);
  }

  Future<List<MonitoringStation>> _loadStationsFromSeed() async {
    try {
      final raw = await rootBundle.loadString('assets/data/stations_seed.json');
      final normalized = raw.replaceFirst('\uFEFF', '').trimLeft();
      final decoded = jsonDecode(normalized) as List<dynamic>;
      return decoded
          .map(_stationFromSeedJson)
          .whereType<MonitoringStation>()
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  MonitoringStation? _stationFromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    final location = _map(data['location']);
    final latitude = _doubleValue(location['latitude']);
    final longitude = _doubleValue(location['longitude']);

    if (latitude == null || longitude == null) {
      return null;
    }

    return MonitoringStation(
      stationCode: _stringValue(data['stationCode']) ?? snapshot.id,
      stationName: _stringValue(data['stationName']) ?? snapshot.id,
      latitude: latitude,
      longitude: longitude,
    );
  }

  MonitoringStation? _stationFromSeedJson(Object? value) {
    final data = _map(value);
    final latitude = _doubleValue(data['latitude']);
    final longitude = _doubleValue(data['longitude']);
    final stationCode = _stringValue(data['stationCode']);
    final stationName = _stringValue(data['stationName']);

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

  double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _radians(lat2 - lat1);
    final dLon = _radians(lon2 - lon1);
    final rLat1 = _radians(lat1);
    final rLat2 = _radians(lat2);

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rLat1) *
            math.cos(rLat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadiusMeters * c;
  }

  double _radians(double degrees) {
    return degrees * math.pi / 180;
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

  String? _stringValue(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }
}

class _StationDistance {
  const _StationDistance({required this.station, required this.meters});

  final MonitoringStation station;
  final double meters;
}
