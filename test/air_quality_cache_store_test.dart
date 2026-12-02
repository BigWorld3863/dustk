import 'dart:convert';

import 'package:dustk/app/firebase_bootstrap.dart';
import 'package:dustk/data/air_quality_cache_store.dart';
import 'package:dustk/models/air_grade.dart';
import 'package:dustk/models/dust_reading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AirQualityCacheStore', () {
    test('uses the previous measurement hour before minute 16', () {
      final slot = AirQualityCacheStore.currentMeasurementSlot(
        DateTime(2026, 6, 23, 13, 15),
      );

      expect(slot, DateTime(2026, 6, 23, 12));
    });

    test('uses the current measurement hour from minute 16', () {
      final slot = AirQualityCacheStore.currentMeasurementSlot(
        DateTime(2026, 6, 23, 13, 16),
      );

      expect(slot, DateTime(2026, 6, 23, 13));
    });

    test('uses the previous refresh slot before minute 16', () {
      final slot = AirQualityCacheStore.currentRefreshSlot(
        DateTime(2026, 6, 23, 13, 15),
      );

      expect(slot, DateTime(2026, 6, 23, 12, 16));
    });

    test('uses the current refresh slot from minute 16', () {
      final slot = AirQualityCacheStore.currentRefreshSlot(
        DateTime(2026, 6, 23, 13, 16),
      );

      expect(slot, DateTime(2026, 6, 23, 13, 16));
    });

    test(
      'does not treat stale data saved after the refresh minute as fresh',
      () {
        final cached = CachedDustReading(
          reading: _reading(dataTime: '2026-06-23 12:00'),
          cachedAt: DateTime(2026, 6, 23, 13, 16),
        );

        expect(cached.isFreshAt(DateTime(2026, 6, 23, 13, 16)), isFalse);
      },
    );

    test('treats the current measurement hour as fresh after minute 16', () {
      final cached = CachedDustReading(
        reading: _reading(dataTime: '2026-06-23 13:00'),
        cachedAt: DateTime(2026, 6, 23, 13, 16),
      );

      expect(cached.isFreshAt(DateTime(2026, 6, 23, 13, 16)), isTrue);
    });

    test('uses backendConfirmedAt for sensor error readings', () {
      final cached = CachedDustReading(
        reading: _reading(
          dataTime: '2026-06-23 12:00',
          pm25Valid: false,
          pm25Status: 'stale',
          grade: AirGrade.sensorError,
          backendConfirmedAt: DateTime(2026, 6, 23, 13, 20),
        ),
        cachedAt: DateTime(2026, 6, 23, 12, 20),
      );

      expect(cached.isFreshAt(DateTime(2026, 6, 23, 13, 30)), isTrue);
    });

    test('expires sensor error readings from a previous confirmed slot', () {
      final cached = CachedDustReading(
        reading: _reading(
          dataTime: '2026-06-23 12:00',
          pm25Valid: false,
          pm25Status: 'stale',
          grade: AirGrade.sensorError,
          backendConfirmedAt: DateTime(2026, 6, 23, 12, 20),
        ),
        cachedAt: DateTime(2026, 6, 23, 13, 20),
      );

      expect(cached.isFreshAt(DateTime(2026, 6, 23, 13, 30)), isFalse);
    });

    test('expires sensor error readings without backend confirmation time', () {
      final cached = CachedDustReading(
        reading: _reading(
          dataTime: '2026-06-23 12:00',
          pm25Valid: false,
          pm25Status: 'stale',
          grade: AirGrade.sensorError,
        ),
        cachedAt: DateTime(2026, 6, 23, 13, 20),
      );

      expect(cached.isFreshAt(DateTime(2026, 6, 23, 13, 30)), isFalse);
    });

    test('only normalizes midnight on a valid calendar date', () {
      final parse = AirQualityCacheStore.parseAirKoreaDataTime;
      expect(parse('2024-02-29 24:00'), DateTime(2024, 3, 1));
      expect(parse('2026-02-29 24:00'), isNull);
      expect(parse('2026-06-23 12:60'), isNull);
      expect(parse('2026-06-23 24:01'), isNull);
    });

    test(
      'keeps legacy readings with zero and omitted validity fields',
      () async {
        final cached = await _loadSavedFields({'pm10': '0'});

        expect(cached?.reading.pm10, 0);
        expect(cached?.reading.pm10Valid, isTrue);
        expect(cached?.reading.pm25Valid, isTrue);
      },
    );

    for (final fields in <Map<String, Object?>>[
      {'stationCode': ''},
      {'pm10': null},
      {'pm25': 'NaN'},
      {'pm25Valid': 'false'},
    ]) {
      test('discards malformed stored reading fields $fields', () async {
        expect(await _loadSavedFields(fields), isNull);
        expect(
          (await SharedPreferences.getInstance()).containsKey(_cacheKey),
          isFalse,
        );
      });
    }
  });
}

const _cacheKey = useFirebaseEmulators
    ? 'dustk.local.lastReading'
    : 'dustk.lastReading';

Future<CachedDustReading?> _loadSavedFields(Map<String, Object?> fields) {
  SharedPreferences.setMockInitialValues({
    _cacheKey: jsonEncode({
      'cachedAt': '2026-06-23T13:20:00',
      'reading': {'stationCode': '111301', 'pm10': 30, 'pm25': 15, ...fields},
    }),
  });
  return const AirQualityCacheStore().loadLastReading();
}

DustReading _reading({
  required String dataTime,
  bool pm10Valid = true,
  bool pm25Valid = true,
  String pm10Status = 'ok',
  String pm25Status = 'ok',
  AirGrade grade = AirGrade.clear,
  DateTime? backendConfirmedAt,
}) {
  return DustReading(
    stationCode: '111301',
    pm10: 30,
    pm25: 15,
    pm10Valid: pm10Valid,
    pm25Valid: pm25Valid,
    pm10Status: pm10Status,
    pm25Status: pm25Status,
    grade: grade,
    stationName: '양천구',
    locationLabel: '서울',
    updatedAt: '2026-06-23 13:16',
    dataTime: dataTime,
    backendConfirmedAt: backendConfirmedAt,
  );
}
