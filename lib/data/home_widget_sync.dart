import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../models/dust_reading.dart';
import '../theme/terminal_theme.dart';

class HomeWidgetSync {
  const HomeWidgetSync();

  static const _androidProvider = 'com.example.dustk.DustkHomeWidgetProvider';
  static const _stationCodeKey = 'stationCode';
  static const _syncStatusKey = 'syncStatus';

  Future<String?> loadStationCode() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }

    try {
      final stationCode = await HomeWidget.getWidgetData<String>(
        _stationCodeKey,
      );
      final trimmed = stationCode?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> updateReading(
    DustReading reading, {
    String syncStatus = 'SYNC_OK',
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>(_stationCodeKey, reading.stationCode),
        HomeWidget.saveWidgetData<String>('stationName', reading.stationName),
        HomeWidget.saveWidgetData<String>(
          'locationLabel',
          reading.locationLabel,
        ),
        HomeWidget.saveWidgetData<String>('gradeLabel', reading.grade.label),
        HomeWidget.saveWidgetData<String>(
          'kernelState',
          reading.grade.kernelState,
        ),
        HomeWidget.saveWidgetData<String>(
          'sensorLabel',
          reading.sensorStateLabel,
        ),
        HomeWidget.saveWidgetData<String>(
          'pm10',
          reading.pm10Valid ? reading.pm10.toString() : '???',
        ),
        HomeWidget.saveWidgetData<String>(
          'pm25',
          reading.pm25Valid ? reading.pm25.toString() : '???',
        ),
        HomeWidget.saveWidgetData<String>(
          'updatedAt',
          reading.displayUpdatedAt,
        ),
        HomeWidget.saveWidgetData<int>(
          'accentColor',
          _argb(colorForAirGrade(reading.grade)),
        ),
        HomeWidget.saveWidgetData<String>(_syncStatusKey, syncStatus),
      ]);

      await HomeWidget.updateWidget(qualifiedAndroidName: _androidProvider);
    } on PlatformException {
      // Home widgets are optional; app data remains valid if the host rejects
      // an update or the widget has not been added yet.
    } catch (_) {
      // Keep dashboard rendering independent from platform widget updates.
    }
  }

  Future<void> updateSyncStatus(String syncStatus) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await HomeWidget.saveWidgetData<String>(_syncStatusKey, syncStatus);
      await HomeWidget.updateWidget(qualifiedAndroidName: _androidProvider);
    } on PlatformException {
      // Keep background refresh failures isolated from app/widget state.
    } catch (_) {
      // The next successful app or background sync will update the widget.
    }
  }

  int _argb(Color color) {
    final alpha = (color.a * 255).round() & 0xff;
    final red = (color.r * 255).round() & 0xff;
    final green = (color.g * 255).round() & 0xff;
    final blue = (color.b * 255).round() & 0xff;
    return alpha << 24 | red << 16 | green << 8 | blue;
  }
}
