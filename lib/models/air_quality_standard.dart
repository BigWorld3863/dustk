import 'air_grade.dart';

enum AirQualityStandardMode { korea, custom }

class AirQualityThresholds {
  const AirQualityThresholds({
    required this.pm10GoodMax,
    required this.pm10NormalMax,
    required this.pm10BadMax,
    required this.pm25GoodMax,
    required this.pm25NormalMax,
    required this.pm25BadMax,
  });

  static const korea = AirQualityThresholds(
    pm10GoodMax: 30,
    pm10NormalMax: 80,
    pm10BadMax: 150,
    pm25GoodMax: 15,
    pm25NormalMax: 35,
    pm25BadMax: 75,
  );

  final int pm10GoodMax;
  final int pm10NormalMax;
  final int pm10BadMax;
  final int pm25GoodMax;
  final int pm25NormalMax;
  final int pm25BadMax;

  bool get isValid =>
      _isAscending(pm10GoodMax, pm10NormalMax, pm10BadMax) &&
      _isAscending(pm25GoodMax, pm25NormalMax, pm25BadMax);

  AirGrade gradeFor({
    required int pm10,
    required int pm25,
    required bool pm10Valid,
    required bool pm25Valid,
  }) {
    if (!pm10Valid || !pm25Valid) {
      return AirGrade.sensorError;
    }

    final pm10Grade = _gradeForValue(
      pm10,
      goodMax: pm10GoodMax,
      normalMax: pm10NormalMax,
      badMax: pm10BadMax,
    );
    final pm25Grade = _gradeForValue(
      pm25,
      goodMax: pm25GoodMax,
      normalMax: pm25NormalMax,
      badMax: pm25BadMax,
    );

    return pm10Grade.severity >= pm25Grade.severity ? pm10Grade : pm25Grade;
  }

  static bool _isAscending(int goodMax, int normalMax, int badMax) {
    return goodMax >= 0 && goodMax < normalMax && normalMax < badMax;
  }

  static AirGrade _gradeForValue(
    int value, {
    required int goodMax,
    required int normalMax,
    required int badMax,
  }) {
    if (value <= goodMax) {
      return AirGrade.clear;
    }
    if (value <= normalMax) {
      return AirGrade.normal;
    }
    if (value <= badMax) {
      return AirGrade.bad;
    }
    return AirGrade.critical;
  }
}

class AirQualityStandardSettings {
  const AirQualityStandardSettings({
    this.mode = AirQualityStandardMode.korea,
    this.customThresholds = AirQualityThresholds.korea,
    this.useNearbyStationFallback = false,
  });

  final AirQualityStandardMode mode;
  final AirQualityThresholds customThresholds;
  final bool useNearbyStationFallback;

  AirQualityThresholds get activeThresholds =>
      mode == AirQualityStandardMode.custom
      ? customThresholds
      : AirQualityThresholds.korea;
}
