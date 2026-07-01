import 'package:dustk/data/air_quality_cache_store.dart';
import 'package:dustk/models/air_grade.dart';
import 'package:dustk/models/dust_reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
  });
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
