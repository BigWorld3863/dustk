import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dustk/data/air_quality_repository.dart';
import 'package:dustk/data/station_locator.dart';
import 'package:dustk/models/air_grade.dart';
import 'package:dustk/models/monitoring_station.dart';
import 'package:dustk/widgets/dashboard_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('displays measured zero for both pollutants', (tester) async {
    final reading = await _repository({
      'pm10': {'value': 0, 'status': 'ok'},
      'pm25': {'value': 0, 'status': 'ok'},
    }).fetchFixedStation();

    expect(reading.pm10Valid, isTrue);
    expect(reading.pm25Valid, isTrue);
    expect(reading.grade, AirGrade.clear);
    await tester.pumpWidget(MaterialApp(home: DustMetrics(reading: reading)));
    expect(find.text('000'), findsNWidgets(2));
  });

  test('reads legacy values without a status and uses the API grade', () async {
    final reading = await _repository({
      'pm10': {'value': '24.5', 'grade1h': '3', 'grade': '4'},
      'pm25': {'value': 12.0},
    }).watchFixedStation().first;

    expect(reading.pm10, 25);
    expect(reading.pm25, 12);
    expect(reading.pm10Valid, isTrue);
    expect(reading.pm25Valid, isTrue);
    expect(reading.pm10Status, 'ok');
    expect(reading.pm25Status, 'ok');
    expect(reading.grade, AirGrade.bad);
  });

  const invalidCases = [
    (description: 'missing pollutant', pollutant: null, status: 'invalid'),
    (
      description: 'missing value',
      pollutant: {'status': 'ok'},
      status: 'invalid',
    ),
    (description: 'null value', pollutant: {'value': null}, status: 'invalid'),
    (
      description: 'unparseable value',
      pollutant: {'value': '-', 'status': 'ok', 'grade1h': 1},
      status: 'invalid',
    ),
    (
      description: 'non-finite number',
      pollutant: {'value': double.nan},
      status: 'invalid',
    ),
    (
      description: 'non-finite string',
      pollutant: {'value': 'Infinity'},
      status: 'invalid',
    ),
    (
      description: 'explicit sensor error with a numeric value',
      pollutant: {'value': 32, 'status': ' Maintenance '},
      status: 'maintenance',
    ),
    (
      description: 'explicit sensor error without a value',
      pollutant: {'status': 'maintenance'},
      status: 'maintenance',
    ),
  ];

  for (final key in ['pm10', 'pm25']) {
    for (final input in invalidCases) {
      testWidgets('$key shows ??? for ${input.description}', (tester) async {
        final reading = await _repository({
          if (key == 'pm25') 'pm10': {'value': 24, 'status': 'OK'},
          if (key == 'pm10') 'pm25': {'value': 12, 'status': 'OK'},
          if (input.pollutant != null) key: input.pollutant,
        }).fetchFixedStation();

        expect(reading.pm10Valid, key != 'pm10');
        expect(reading.pm25Valid, key != 'pm25');
        expect(reading.pm10Status, key == 'pm10' ? input.status : 'ok');
        expect(reading.pm25Status, key == 'pm25' ? input.status : 'ok');
        expect(reading.grade, AirGrade.sensorError);
        expect(
          reading.sensorStateLabel,
          input.status == 'maintenance' ? '점검및교정' : '자료이상',
        );

        await tester.pumpWidget(
          MaterialApp(home: DustMetrics(reading: reading)),
        );
        expect(find.text('???'), findsOneWidget);
        expect(find.text(key == 'pm10' ? '012' : '024'), findsOneWidget);
      });
    }
  }

  group('nearest station fallback', () {
    test('returns a complete A without reading B', () async {
      final firestore = _Firestore({'A': _complete, 'B': _complete});
      final locator = _Locator(['A', 'B']);
      final reading = await _nearby(firestore, locator: locator)
          .fetchNearestStation(
            preferLastKnownPosition: true,
            useNearbyStationFallback: true,
          );

      expect(reading.stationCode, 'A');
      expect(firestore.reads, ['A']);
      expect(locator.requests, [(limit: 2, preferLastKnownPosition: true)]);
    });

    for (final primary in ['missing', 'partial']) {
      test('uses the entire B observation when A is $primary', () async {
        final firestore = _Firestore({
          if (primary == 'partial') 'A': _partial,
          'B': {
            ..._complete,
            'dataTime': '2026-11-30 10:00',
            'stationName': 'SECOND STATION',
          },
        });

        final reading = await _nearby(
          firestore,
        ).fetchNearestStation(useNearbyStationFallback: true);

        expect(reading.stationCode, 'B');
        expect(reading.stationName, 'SECOND STATION');
        expect(reading.dataTime, '2026-11-30 10:00');
        expect((reading.pm10, reading.pm25), (0, 12));
        expect(firestore.reads, ['A', 'B']);
      });
    }

    for (final secondary in ['partial', 'missing', 'cache', 'server error']) {
      _Firestore firestoreWithSecondary({required bool hasPrimary}) {
        return _Firestore(
          {
            if (hasPrimary) 'A': _partial,
            if (secondary == 'partial') 'B': _partial,
            if (secondary == 'cache') 'B': _complete,
          },
          fromCache: {if (secondary == 'cache') 'B'},
          errors: {if (secondary == 'server error') 'B': _unavailable()},
        );
      }

      test('preserves partial A when B is $secondary', () async {
        final firestore = firestoreWithSecondary(hasPrimary: true);
        final reading = await _nearby(
          firestore,
        ).fetchNearestStation(useNearbyStationFallback: true);

        expect(reading.stationCode, 'A');
        expect(reading.pm10Valid, isFalse);
        expect(reading.pm25, 35);
        expect(firestore.reads, ['A', 'B']);
      });

      test('preserves missing A error when B is $secondary', () async {
        final firestore = firestoreWithSecondary(hasPrimary: false);

        await expectLater(
          _nearby(
            firestore,
          ).fetchNearestStation(useNearbyStationFallback: true),
          throwsA(_missingDocument('A')),
        );
        expect(firestore.reads, ['A', 'B']);
      });
    }

    test('does not recover from an unexpected B error', () async {
      final error = ArgumentError('unexpected failure');
      final firestore = _Firestore({'A': _partial}, errors: {'B': error});

      await expectLater(
        _nearby(firestore).fetchNearestStation(useNearbyStationFallback: true),
        throwsA(same(error)),
      );
      expect(firestore.reads, ['A', 'B']);
    });

    for (final code in [
      'unavailable',
      'deadline-exceeded',
      'permission-denied',
    ]) {
      test('does not query B on A $code', () async {
        final error = FirebaseException(plugin: 'cloud_firestore', code: code);
        final firestore = _Firestore({'B': _complete}, errors: {'A': error});

        await expectLater(
          _nearby(
            firestore,
          ).fetchNearestStation(useNearbyStationFallback: true),
          throwsA(same(error)),
        );
        expect(firestore.reads, ['A']);
      });
    }

    for (final exists in [true, false]) {
      test('rejects a cached ${exists ? 'existing' : 'missing'} A', () async {
        final firestore = _Firestore(
          {if (exists) 'A': _complete, 'B': _complete},
          fromCache: {'A'},
        );

        await expectLater(
          _nearby(
            firestore,
          ).fetchNearestStation(useNearbyStationFallback: true),
          throwsA(_cachedDocument),
        );
        expect(firestore.reads, ['A']);
      });
    }

    for (final fallback in [false, true]) {
      final stations = fallback ? ['A'] : ['A', 'B'];
      final description = fallback ? 'with one candidate' : 'with fallback off';

      test('propagates missing A $description', () async {
        final firestore = _Firestore({'B': _complete});
        final locator = _Locator(stations);

        await expectLater(
          _nearby(
            firestore,
            locator: locator,
          ).fetchNearestStation(useNearbyStationFallback: fallback),
          throwsA(_missingDocument('A')),
        );
        expect(firestore.reads, ['A']);
        expect(locator.requests.single.limit, fallback ? 2 : 1);
      });

      test('returns partial A $description', () async {
        final firestore = _Firestore({'A': _partial, 'B': _complete});
        final reading = await _nearby(
          firestore,
          locator: _Locator(stations),
        ).fetchNearestStation(useNearbyStationFallback: fallback);

        expect(reading.stationCode, 'A');
        expect(reading.pm10Valid, isFalse);
        expect(firestore.reads, ['A']);
      });
    }

    test('propagates location failure without reading a document', () async {
      final error = StateError('Location permission is denied.');
      final firestore = _Firestore({'A': _complete});

      await expectLater(
        _nearby(
          firestore,
          locator: _Locator(['A'], error: error),
        ).fetchNearestStation(useNearbyStationFallback: true),
        throwsA(same(error)),
      );
      expect(firestore.reads, isEmpty);
    });

    test('refresh can return B while the initial lookup of A fails', () async {
      final firestore = _Firestore({'B': _complete});
      final reading = await _nearby(firestore).refreshNearestStation(
        currentStationCode: 'A',
        useNearbyStationFallback: true,
      );

      expect(reading.stationCode, 'B');
      expect(firestore.reads, ['A', 'A', 'B']);
    });
  });

  test(
    'direct server reads and watches still reject missing and cached documents',
    () async {
      final firestore = _Firestore(
        {'cached': _complete},
        fromCache: {'cached'},
      );
      final repository = AirQualityRepository(firestore: firestore);

      await expectLater(
        repository.fetchStation('missing'),
        throwsA(_missingDocument('missing')),
      );
      await expectLater(
        repository.watchStation('missing'),
        emitsError(_missingDocument('missing')),
      );
      await expectLater(
        repository.fetchStation('cached'),
        throwsA(_cachedDocument),
      );
      await expectLater(
        repository.watchStation('cached'),
        emitsError(_cachedDocument),
      );
    },
  );
}

AirQualityRepository _repository(Map<String, Object?> pollutants) {
  return AirQualityRepository(
    firestore: _Firestore({
      AirQualityRepository.fixedStationCode: {'pollutants': pollutants},
    }),
  );
}

const _complete = {
  'pollutants': {
    'pm10': {'value': 0},
    'pm25': {'value': 12},
  },
};

const _partial = {
  'pollutants': {
    'pm25': {'value': 35},
  },
};

Matcher _missingDocument(String code) => isA<StateError>().having(
  (error) => error.message,
  'message',
  'Missing air quality document: $code',
);

final _cachedDocument = isA<StateError>().having(
  (error) => error.message,
  'message',
  'Air quality data is from offline cache.',
);

FirebaseException _unavailable() =>
    FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');

AirQualityRepository _nearby(_Firestore firestore, {_Locator? locator}) =>
    AirQualityRepository(
      firestore: firestore,
      locator: locator ?? _Locator(['A', 'B']),
    );

class _Locator extends Fake implements StationLocator {
  _Locator(this.codes, {this.error});

  final List<String> codes;
  final Object? error;
  final requests = <({int limit, bool preferLastKnownPosition})>[];

  @override
  Future<MonitoringStation> findNearestStation({
    bool preferLastKnownPosition = false,
  }) async => (await findNearestStations(
    limit: 1,
    preferLastKnownPosition: preferLastKnownPosition,
  )).single;

  @override
  Future<List<MonitoringStation>> findNearestStations({
    bool preferLastKnownPosition = false,
    int limit = 2,
  }) async {
    requests.add((
      limit: limit,
      preferLastKnownPosition: preferLastKnownPosition,
    ));
    if (error case final error?) throw error;
    return [
      for (final code in codes.take(limit))
        MonitoringStation(
          stationCode: code,
          stationName: code,
          latitude: 0,
          longitude: 0,
        ),
    ];
  }
}

class _Firestore extends Fake implements FirebaseFirestore {
  _Firestore(
    this.documents, {
    this.fromCache = const {},
    this.errors = const {},
  });

  final Map<String, Map<String, dynamic>> documents;
  final Set<String> fromCache;
  final Map<String, Object> errors;
  final reads = <String>[];

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    expect(collectionPath, 'airQualityLatest');
    return _Collection(this);
  }
}

// These test doubles supply synthetic snapshots without a Firebase connection.
// ignore: subtype_of_sealed_class
class _Collection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _Collection(this._store);

  final _Firestore _store;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    return _Document(_store, path!);
  }
}

// ignore: subtype_of_sealed_class
class _Document extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Document(this._store, this.code);

  final _Firestore _store;
  final String code;

  _Snapshot get snapshot => _Snapshot(
    code,
    _store.documents[code],
    _store.fromCache.contains(code),
  );

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    expect(options?.source, Source.server);
    _store.reads.add(code);
    if (_store.errors[code] case final error?) throw error;
    return snapshot;
  }

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    expect(includeMetadataChanges, isTrue);
    return Stream.value(snapshot);
  }
}

// ignore: subtype_of_sealed_class
class _Snapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snapshot(this.id, this.fields, this.fromCache);

  final Map<String, dynamic>? fields;
  final bool fromCache;

  @override
  final String id;

  @override
  SnapshotMetadata get metadata => _SnapshotMetadata(fromCache);

  @override
  Map<String, dynamic>? data() => fields;
}

class _SnapshotMetadata extends Fake implements SnapshotMetadata {
  _SnapshotMetadata(this.isFromCache);

  @override
  final bool isFromCache;
}
