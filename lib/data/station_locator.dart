import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class MonitoringStation {
  const MonitoringStation({
    required this.stationCode,
    required this.stationName,
    required this.latitude,
    required this.longitude,
  });

  final String stationCode;
  final String stationName;
  final double latitude;
  final double longitude;
}

class StationLocator {
  StationLocator({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<MonitoringStation> findNearestStation() async {
    final positionFuture = _currentPosition();
    final stationsFuture = _loadStations();
    final position = await positionFuture;
    final stations = await stationsFuture;

    if (stations.isEmpty) {
      throw StateError('No monitoring stations available.');
    }

    MonitoringStation? nearest;
    var nearestDistance = double.infinity;
    for (final station in stations) {
      final distance = _distanceMeters(
        position.latitude,
        position.longitude,
        station.latitude,
        station.longitude,
      );
      if (distance < nearestDistance) {
        nearest = station;
        nearestDistance = distance;
      }
    }

    return nearest!;
  }

  Future<Position> _currentPosition() async {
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

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 8),
      ),
    );
  }

  Future<List<MonitoringStation>> _loadStations() async {
    final snapshot = await _firestore.collection('stations').get();
    if (snapshot.metadata.isFromCache) {
      throw StateError('Station data is from offline cache.');
    }

    return snapshot.docs
        .map(_stationFromSnapshot)
        .whereType<MonitoringStation>()
        .toList(growable: false);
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

  double _distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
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
