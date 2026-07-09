import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import 'air_quality_cache_store.dart';
import 'air_quality_repository.dart';
import 'home_widget_sync.dart';
import 'network_status.dart';

const _homeWidgetRefreshUniqueName = 'dustk.home_widget.refresh.periodic';
const _homeWidgetRefreshTaskName = 'dustk.home_widget.refresh';

@pragma('vm:entry-point')
void homeWidgetBackgroundCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    DartPluginRegistrant.ensureInitialized();

    if (taskName != _homeWidgetRefreshTaskName) {
      return true;
    }

    return HomeWidgetBackgroundRefresh.runTask();
  });
}

class HomeWidgetBackgroundRefresh {
  const HomeWidgetBackgroundRefresh._();

  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await Workmanager().initialize(homeWidgetBackgroundCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        _homeWidgetRefreshUniqueName,
        _homeWidgetRefreshTaskName,
        frequency: const Duration(minutes: 30),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    } catch (_) {
      // Widget background refresh is best-effort. The in-app dashboard remains
      // the source of truth if scheduling is rejected by the platform.
    }
  }

  @pragma('vm:entry-point')
  static Future<bool> runTask() async {
    const widgetSync = HomeWidgetSync();

    try {
      if (!await const NetworkStatus().isConnected) {
        await widgetSync.updateSyncStatus('SYNC_FAIL: NETWORK');
        return true;
      }

      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      final stationCode =
          await widgetSync.loadStationCode() ??
          (await const AirQualityCacheStore().loadLastReading())
              ?.reading
              .stationCode;
      if (stationCode == null || stationCode.trim().isEmpty) {
        await widgetSync.updateSyncStatus('SYNC_WAIT: STATION');
        return true;
      }

      final reading = await AirQualityRepository().fetchStation(stationCode);
      await const AirQualityCacheStore().saveLastReading(reading);
      await widgetSync.updateReading(reading);
      return true;
    } catch (_) {
      await widgetSync.updateSyncStatus('SYNC_FAIL: SERVER');
      return true;
    }
  }
}
