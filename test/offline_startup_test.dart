import 'dart:async';

import 'package:dustk/data/air_quality_cache_store.dart';
import 'package:dustk/data/air_quality_repository.dart';
import 'package:dustk/data/air_quality_standard_store.dart';
import 'package:dustk/models/air_grade.dart';
import 'package:dustk/models/air_quality_standard.dart';
import 'package:dustk/models/dust_reading.dart';
import 'package:dustk/screens/boot_sequence_screen.dart';
import 'package:dustk/widgets/dashboard_sections.dart';
import 'package:firebase_core/firebase_core.dart';
// The FlutterFire SDK provides this mock for its native initialization channel.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('fresh offline cache ages at minute 16 with no network work', (
    tester,
  ) async {
    await _seed(_reading(dataTime: '2026-12-02 13:00'));
    final boot = _BootHarness(tester, now: DateTime(2026, 12, 2, 14, 15));
    await boot.start();

    expect(find.text('OFFLINE / CACHED'), findsOneWidget);
    expect(find.text('OBSERVED 2026-12-02 13:00'), findsOneWidget);
    expect(find.text('> location=STATION A'), findsOneWidget);
    expect(find.text('025'), findsOneWidget);

    await tester.pump(const Duration(minutes: 1));

    expect(find.text('OFFLINE / STALE'), findsOneWidget);
    expect(find.text('OBSERVED 2026-12-02 13:00'), findsOneWidget);
    expect(boot.repository.requests, isEmpty);
    expect(boot.repository.watched, isEmpty);
    expect(boot.cache.writes, isEmpty);
    expect(boot.widgetCalls, isEmpty);
    await boot.close();
  });

  testWidgets('a recent server confirmation leaves an old observation stale', (
    tester,
  ) async {
    await _setFallback(true);
    await _seed(
      _reading(
        dataTime: '2026-12-01 12:00',
        pm25Valid: false,
        confirmedAt: DateTime(2026, 12, 2, 14, 20),
      ),
    );
    final boot = _BootHarness(tester);
    await boot.start();

    expect(find.text('OFFLINE / STALE'), findsOneWidget);
    expect(find.text('OBSERVED 2026-12-01 12:00'), findsOneWidget);
    expect(find.text('???'), findsOneWidget);
    expect(find.text('025'), findsOneWidget);
    expect(boot.repository.requests, isEmpty);
    await boot.close();
  });

  for (final dataTime in <String?>[null, '2026-02-30 13:00']) {
    testWidgets('shows unknown observation time for $dataTime', (tester) async {
      await _seed(_reading(dataTime: dataTime));
      final boot = _BootHarness(tester);
      await boot.start();

      expect(find.text('OFFLINE / STALE'), findsOneWidget);
      expect(find.text('OBSERVED UNKNOWN'), findsOneWidget);
      expect(find.textContaining('APP FETCH TIME'), findsNothing);
      await boot.close();
    });
  }

  testWidgets('shows the next calendar day for a midnight observation', (
    tester,
  ) async {
    await _seed(_reading(dataTime: '2026-12-01 24:00'));
    final boot = _BootHarness(tester, now: DateTime(2026, 12, 2, 0, 17));
    await boot.start();

    expect(find.text('OFFLINE / CACHED'), findsOneWidget);
    expect(find.text('OBSERVED 2026-12-02 00:00'), findsOneWidget);
    await boot.close();
  });

  testWidgets('boot retries without a cache and recovers when online', (
    tester,
  ) async {
    final boot = _BootHarness(tester);
    await boot.start();

    expect(find.textContaining('저장된 관측값이 없습니다.'), findsOneWidget);
    expect(find.textContaining('OBSERVED'), findsNothing);
    await tester.tap(find.text('RETRY'));
    await boot.finishBoot();
    expect(find.text('RETRY'), findsOneWidget);
    expect(boot.repository.requests, isEmpty);

    boot.connected = true;
    await tester.tap(find.text('RETRY'));
    await tester.pump();
    expect(boot.repository.requests.single.preferLastKnownPosition, isTrue);
    boot.repository.requests.single.result.complete(_serverReading);
    await boot.finishBoot();

    expect(find.text('> location=STATION B'), findsOneWidget);
    expect(find.text('> update=2026-12-02 14:00'), findsOneWidget);
    expect(boot.cache.writes.map((reading) => reading.stationCode), ['B']);
    expect(boot.repository.requests.last.preferLastKnownPosition, isFalse);
    expect(boot.repository.watched, ['B']);
  });

  testWidgets('retry preserves cache on failure then recovers on a pull', (
    tester,
  ) async {
    await _setFallback(true);
    await _seed(_reading(dataTime: '2026-12-02 12:00'));
    final boot = _BootHarness(tester);
    await boot.start();

    await boot.tapRetry();
    expect(find.text('관측값을 갱신하지 못했습니다.'), findsOneWidget);
    expect(boot.repository.requests, isEmpty);

    boot.connected = true;
    await tester.tap(find.text('RETRY'));
    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();
    expect(find.text('RETRYING...'), findsOneWidget);
    expect(boot.repository.requests, hasLength(1));
    await boot.pullToRefresh();
    expect(boot.repository.requests, hasLength(1));
    boot.repository.requests.single.result.completeError(StateError('server'));
    await tester.pumpAndSettle();

    expect(find.text('OFFLINE / STALE'), findsOneWidget);
    expect(find.text('OBSERVED 2026-12-02 12:00'), findsOneWidget);
    expect(find.text('관측값을 갱신하지 못했습니다.'), findsOneWidget);
    expect(boot.cache.writes, isEmpty);
    expect(boot.widgetCalls, isEmpty);
    expect(boot.repository.watched, isEmpty);

    await boot.pullToRefresh();
    expect(boot.repository.requests, hasLength(2));
    expect(boot.repository.requests.last.useNearbyStationFallback, isTrue);
    boot.repository.requests.last.result.complete(_serverReading);
    await tester.pumpAndSettle();

    expect(find.text('> location=STATION B'), findsOneWidget);
    expect(find.textContaining('OFFLINE /'), findsNothing);
    expect(boot.repository.watched, ['B']);
    expect(boot.cache.writes.map((reading) => reading.stationCode), ['B']);
    expect(
      boot.widgetCalls.where((call) => call.method == 'updateWidget'),
      hasLength(1),
    );
  });

  testWidgets('settings invalidate pending reads and apply to the next retry', (
    tester,
  ) async {
    await _setFallback(true);
    final saved = _reading(dataTime: '2026-12-02 14:00');
    await _seed(saved);
    final boot = _BootHarness(tester);
    await boot.start();
    boot.connected = true;
    await boot.tapRetry();
    expect(boot.repository.requests.single.useNearbyStationFallback, isTrue);

    await boot.changeFallback(false);
    boot.repository.requests.single.result.complete(_serverReading);
    await tester.pumpAndSettle();

    expect(boot.cache.writes, isEmpty);
    expect(find.text('OFFLINE / CACHED'), findsOneWidget);
    await boot.tapRetry();
    expect(boot.repository.requests.last.useNearbyStationFallback, isFalse);
    boot.repository.requests.last.result.complete(saved);
    await tester.pumpAndSettle();

    expect(find.textContaining('OFFLINE /'), findsNothing);
    expect(boot.repository.watched, ['A']);
  });

  testWidgets('a setting change during a cache write leaves it accepted', (
    tester,
  ) async {
    await _setFallback(true);
    await _seed(_reading(dataTime: '2026-12-02 14:00'));
    final boot = _BootHarness(tester);
    final write = Completer<void>();
    boot.cache.beforeSave = () => write.future;
    await boot.start();
    boot.connected = true;
    await boot.tapRetry();
    boot.repository.requests.single.result.complete(_serverReading);
    await tester.pumpAndSettle();

    expect(find.text('OFFLINE / CACHED'), findsOneWidget);
    expect(boot.repository.watched, isEmpty);
    expect(boot.widgetCalls, isEmpty);
    await boot.changeFallback(false);
    write.complete();
    await tester.pumpAndSettle();

    expect(find.text('> location=STATION B'), findsOneWidget);
    expect(boot.repository.requests, hasLength(1));
    expect(boot.repository.watched, ['B']);
    expect(
      (await const AirQualityCacheStore().loadLastReading())
          ?.reading
          .stationCode,
      'B',
    );
    expect(
      (await const AirQualityStandardStore().load()).useNearbyStationFallback,
      isFalse,
    );
  });

  testWidgets('a failed cache write keeps the cached screen retryable', (
    tester,
  ) async {
    await _seed(_reading(dataTime: '2026-12-02 12:00'));
    final boot = _BootHarness(tester);
    boot.cache.beforeSave = () async => throw StateError('storage');
    await boot.start();
    boot.connected = true;
    await boot.tapRetry();
    boot.repository.requests.single.result.complete(_serverReading);
    await tester.pumpAndSettle();

    expect(find.text('OFFLINE / STALE'), findsOneWidget);
    expect(find.text('OBSERVED 2026-12-02 12:00'), findsOneWidget);
    expect(find.text('RETRY'), findsOneWidget);
    expect(boot.repository.watched, isEmpty);
    expect(boot.widgetCalls, isEmpty);
    await boot.close();
  });

  for (final fallback in [false, true]) {
    testWidgets(
      'online partial cache follows nearby station fallback=$fallback',
      (tester) async {
        await _setFallback(fallback);
        await _seed(
          _reading(
            pm25Valid: false,
            confirmedAt: DateTime(2026, 12, 2, 14, 20),
          ),
        );
        final boot = _BootHarness(tester)..connected = true;
        await boot.start();

        expect(
          boot.repository.requests.single.preferLastKnownPosition,
          fallback,
        );
        expect(
          boot.repository.requests.single.useNearbyStationFallback,
          fallback,
        );
        if (fallback) {
          boot.repository.requests.single.result.complete(_serverReading);
          await boot.finishBoot();
        }
        expect(
          find.text('> location=STATION ${fallback ? 'B' : 'A'}'),
          findsOneWidget,
        );
        expect(find.textContaining('OFFLINE /'), findsNothing);
      },
    );
  }

  testWidgets('online boot reuses a fresh observation with both values', (
    tester,
  ) async {
    await _setFallback(true);
    await _seed(_reading(dataTime: '2026-12-02 14:00'));
    final boot = _BootHarness(tester)..connected = true;
    await boot.start();

    expect(find.text('> location=STATION A'), findsOneWidget);
    expect(find.text('> update=2026-12-02 14:00'), findsOneWidget);
    expect(boot.repository.requests.single.preferLastKnownPosition, isFalse);
    expect(boot.cache.writes, isEmpty);
    expect(boot.repository.watched, ['A']);
  });

  testWidgets(
    'online boot replaces a stale cache with the server observation',
    (tester) async {
      await _seed(_reading(dataTime: '2026-12-02 12:00'));
      final boot = _BootHarness(tester)..connected = true;
      await boot.start();
      expect(boot.repository.requests.single.preferLastKnownPosition, isTrue);
      boot.repository.requests.single.result.complete(_serverReading);
      await boot.finishBoot();

      expect(find.text('> location=STATION B'), findsOneWidget);
      expect(boot.cache.writes.map((reading) => reading.stationCode), ['B']);
      expect(boot.repository.watched, ['B']);
    },
  );

  testWidgets('online failure with a stale cache remains a boot error', (
    tester,
  ) async {
    await _seed(_reading(dataTime: '2026-12-02 12:00'));
    final boot = _BootHarness(tester)..connected = true;
    await boot.start();
    expect(boot.repository.requests.single.preferLastKnownPosition, isTrue);
    boot.repository.requests.single.result.completeError(StateError('server'));
    await boot.finishBoot();

    expect(find.textContaining('네트워크 및 위치 권한'), findsOneWidget);
    expect(find.text('RETRY'), findsOneWidget);
    expect(find.textContaining('OFFLINE /'), findsNothing);
    expect(boot.cache.writes, isEmpty);
  });
}

Future<void> _seed(DustReading reading) => const AirQualityCacheStore()
    .saveLastReading(reading, cachedAt: DateTime(2026, 12, 2, 14, 20));

Future<void> _setFallback(bool enabled) => const AirQualityStandardStore().save(
  AirQualityStandardSettings(useNearbyStationFallback: enabled),
);

DustReading _reading({
  String? dataTime,
  bool pm25Valid = true,
  DateTime? confirmedAt,
}) => DustReading(
  stationCode: 'A',
  stationName: 'STATION A',
  locationLabel: 'SEOUL',
  updatedAt: 'APP FETCH TIME',
  dataTime: dataTime,
  backendConfirmedAt: confirmedAt,
  pm10: 25,
  pm25: pm25Valid ? 12 : 0,
  pm25Valid: pm25Valid,
  pm25Status: pm25Valid ? 'ok' : 'maintenance',
  grade: pm25Valid ? AirGrade.clear : AirGrade.sensorError,
);

const _serverReading = DustReading(
  stationCode: 'B',
  stationName: 'STATION B',
  locationLabel: 'SEOUL',
  updatedAt: 'APP FETCH TIME',
  dataTime: '2026-12-02 14:00',
  pm10: 34,
  pm25: 18,
  grade: AirGrade.normal,
);

class _BootHarness {
  _BootHarness(this.tester, {DateTime? now})
    : now = now ?? DateTime(2026, 12, 2, 14, 30);

  final WidgetTester tester;
  final DateTime now;
  final cache = _TrackingCacheStore();
  final repository = _BootRepository();
  final widgetCalls = <MethodCall>[];
  bool connected = false;

  Future<void> start() async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => [connected ? 'wifi' : 'none'],
    );
    messenger.setMockMethodCallHandler(const MethodChannel('home_widget'), (
      call,
    ) async {
      widgetCalls.add(call);
      return true;
    });
    final clock = tester.binding.clock;
    final start = clock.now();
    await tester.pumpWidget(
      MaterialApp(
        home: BootSequenceScreen(
          repository: repository,
          cacheStore: cache,
          now: () => now.add(clock.now().difference(start)),
        ),
      ),
    );
    await finishBoot();
  }

  Future<void> finishBoot() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    for (var step = 0; step < 3; step++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapRetry() async {
    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();
  }

  Future<void> pullToRefresh() async {
    await tester.drag(find.byType(ListView), const Offset(0, 180));
    await tester.pump();
  }

  Future<void> changeFallback(bool enabled) async {
    tester
        .widget<DashboardSettingsPanel>(find.byType(DashboardSettingsPanel))
        .onNearbyStationFallbackChanged(enabled);
    await tester.pumpAndSettle();
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }
}

class _TrackingCacheStore extends AirQualityCacheStore {
  final writes = <DustReading>[];
  Future<void> Function()? beforeSave;

  @override
  Future<void> saveLastReading(
    DustReading reading, {
    DateTime? cachedAt,
  }) async {
    writes.add(reading);
    await beforeSave?.call();
    await super.saveLastReading(reading, cachedAt: cachedAt);
  }
}

class _BootRepository extends Fake implements AirQualityRepository {
  final requests =
      <
        ({
          bool preferLastKnownPosition,
          bool useNearbyStationFallback,
          Completer<DustReading> result,
        })
      >[];
  final watched = <String>[];

  @override
  Future<DustReading> fetchNearestStation({
    bool preferLastKnownPosition = false,
    bool useNearbyStationFallback = false,
  }) {
    final result = Completer<DustReading>();
    requests.add((
      preferLastKnownPosition: preferLastKnownPosition,
      useNearbyStationFallback: useNearbyStationFallback,
      result: result,
    ));
    return result.future;
  }

  @override
  Stream<DustReading> watchStation(String stationCode) {
    watched.add(stationCode);
    return const Stream.empty();
  }
}
