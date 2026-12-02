import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dustk/data/air_quality_repository.dart';
import 'package:dustk/models/air_grade.dart';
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
}

AirQualityRepository _repository(Map<String, Object?> pollutants) {
  return AirQualityRepository(
    firestore: _Firestore({'pollutants': pollutants}),
  );
}

class _Firestore extends Fake implements FirebaseFirestore {
  _Firestore(this.fields);

  final Map<String, dynamic> fields;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    expect(collectionPath, 'airQualityLatest');
    return _Collection(fields);
  }
}

// These test doubles supply synthetic snapshots without a Firebase connection.
// ignore: subtype_of_sealed_class
class _Collection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.fields);

  final Map<String, dynamic> fields;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    expect(path, AirQualityRepository.fixedStationCode);
    return _Document(fields);
  }
}

// ignore: subtype_of_sealed_class
class _Document extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Document(this.fields);

  final Map<String, dynamic> fields;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    expect(options?.source, Source.server);
    return _Snapshot(fields);
  }

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    expect(includeMetadataChanges, isTrue);
    return Stream.value(_Snapshot(fields));
  }
}

// ignore: subtype_of_sealed_class
class _Snapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snapshot(this.fields);

  final Map<String, dynamic> fields;

  @override
  String get id => AirQualityRepository.fixedStationCode;

  @override
  SnapshotMetadata get metadata => _ServerMetadata();

  @override
  Map<String, dynamic> data() => fields;
}

class _ServerMetadata extends Fake implements SnapshotMetadata {
  @override
  bool get isFromCache => false;
}
