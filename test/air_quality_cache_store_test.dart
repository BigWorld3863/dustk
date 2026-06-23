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
  });
}

DustReading _reading({required String dataTime}) {
  return DustReading(
    stationCode: '111301',
    pm10: 30,
    pm25: 15,
    grade: AirGrade.clear,
    stationName: '양천구',
    locationLabel: '서울',
    updatedAt: '2026-06-23 13:16',
    dataTime: dataTime,
  );
}
