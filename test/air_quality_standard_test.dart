import 'package:dustk/data/air_quality_standard_store.dart';
import 'package:dustk/models/air_grade.dart';
import 'package:dustk/models/air_quality_standard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AirQualityThresholds', () {
    const thresholds = AirQualityThresholds.korea;

    test('uses inclusive Korean boundaries', () {
      expect(_grade(thresholds, pm10: 30, pm25: 15), AirGrade.clear);
      expect(_grade(thresholds, pm10: 31, pm25: 16), AirGrade.normal);
      expect(_grade(thresholds, pm10: 80, pm25: 35), AirGrade.normal);
      expect(_grade(thresholds, pm10: 81, pm25: 36), AirGrade.bad);
      expect(_grade(thresholds, pm10: 150, pm25: 75), AirGrade.bad);
      expect(_grade(thresholds, pm10: 151, pm25: 76), AirGrade.critical);
    });

    test('uses the worse pollutant grade', () {
      expect(_grade(thresholds, pm10: 10, pm25: 40), AirGrade.bad);
      expect(_grade(thresholds, pm10: 170, pm25: 5), AirGrade.critical);
    });

    test('sensor error overrides custom thresholds', () {
      expect(
        thresholds.gradeFor(
          pm10: 10,
          pm25: 5,
          pm10Valid: false,
          pm25Valid: true,
        ),
        AirGrade.sensorError,
      );
    });

    test('rejects unordered thresholds', () {
      const invalid = AirQualityThresholds(
        pm10GoodMax: 80,
        pm10NormalMax: 30,
        pm10BadMax: 150,
        pm25GoodMax: 15,
        pm25NormalMax: 35,
        pm25BadMax: 75,
      );

      expect(invalid.isValid, isFalse);
    });
  });

  test('stores and restores custom settings', () async {
    SharedPreferences.setMockInitialValues({});
    const store = AirQualityStandardStore();
    const custom = AirQualityThresholds(
      pm10GoodMax: 20,
      pm10NormalMax: 50,
      pm10BadMax: 100,
      pm25GoodMax: 10,
      pm25NormalMax: 25,
      pm25BadMax: 50,
    );

    await store.save(
      const AirQualityStandardSettings(
        mode: AirQualityStandardMode.custom,
        customThresholds: custom,
        useNearbyStationFallback: true,
      ),
    );
    final restored = await store.load();

    expect(restored.mode, AirQualityStandardMode.custom);
    expect(restored.customThresholds.pm10GoodMax, 20);
    expect(restored.customThresholds.pm10NormalMax, 50);
    expect(restored.customThresholds.pm10BadMax, 100);
    expect(restored.customThresholds.pm25GoodMax, 10);
    expect(restored.customThresholds.pm25NormalMax, 25);
    expect(restored.customThresholds.pm25BadMax, 50);
    expect(restored.useNearbyStationFallback, isTrue);
  });
}

AirGrade _grade(
  AirQualityThresholds thresholds, {
  required int pm10,
  required int pm25,
}) {
  return thresholds.gradeFor(
    pm10: pm10,
    pm25: pm25,
    pm10Valid: true,
    pm25Valid: true,
  );
}
