import 'dart:async';

import 'package:dustk/data/air_quality_cache_store.dart';
import 'package:dustk/data/air_quality_repository.dart';
import 'package:dustk/models/air_grade.dart';
import 'package:dustk/models/air_quality_standard.dart';
import 'package:dustk/models/dust_reading.dart';
import 'package:dustk/screens/dust_dashboard_screen.dart';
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

  for (final currentFailsFirst in [true, false]) {
    testWidgets('shows the nearest result when the current read fails '
        '(current completes ${currentFailsFirst ? 'first' : 'last'})', (
      tester,
    ) async {
      final repository = _RefreshRepository();
      await _showDashboard(tester, repository);
      await _pullToRefresh(tester);

      if (currentFailsFirst) {
        repository.current.single.completeError(StateError('missing A'));
        await tester.pump();
        repository.nearest.single.complete(_stationB);
      } else {
        repository.nearest.single.complete(_stationB);
        await tester.pump();
        expect(find.text('> location=STATION A'), findsOneWidget);
        repository.current.single.completeError(StateError('missing A'));
      }
      await _finishRefresh(tester);

      expect(find.text('> location=STATION B'), findsOneWidget);
      expect(repository.watched, contains('B'));
      expect(await _cachedStation(), 'B');
    });
  }

  for (final nearestFailsFirst in [true, false]) {
    testWidgets('keeps the current station after a nearest failure '
        '(nearest completes ${nearestFailsFirst ? 'first' : 'last'})', (
      tester,
    ) async {
      final repository = _RefreshRepository();
      await _showDashboard(tester, repository);
      await _pullToRefresh(tester);

      if (nearestFailsFirst) {
        repository.nearest.single.completeError(StateError('location failed'));
        await tester.pump();
      }
      repository.current.single.complete(_stationA);
      await _finishRefresh(tester);
      if (!nearestFailsFirst) {
        repository.nearest.single.completeError(StateError('location failed'));
        await tester.pumpAndSettle();
      }

      expect(find.text('> location=STATION A'), findsOneWidget);
      expect(await _cachedStation(), 'A');
    });
  }

  testWidgets('failed reads keep the cache and retry with no station code', (
    tester,
  ) async {
    final repository = _RefreshRepository();
    await const AirQualityCacheStore().saveLastReading(_stationA);
    await _showDashboard(tester, repository);
    await _pullToRefresh(tester);

    repository.current.single.completeError(StateError('missing A'));
    await tester.pump();
    repository.nearest.single.completeError(StateError('no usable station'));
    await _finishRefresh(tester);

    expect(find.text('> location=NO SIGNAL'), findsOneWidget);
    expect(await _cachedStation(), 'A');
    expect(repository.watched, isNot(contains('')));

    await _pullToRefresh(tester);
    repository.nearest.last.completeError(StateError('no usable station'));
    await _finishRefresh(tester);
    expect(find.text('> location=NO SIGNAL'), findsOneWidget);
    expect(await _cachedStation(), 'A');

    await _pullToRefresh(tester);
    expect(repository.currentCodes, ['A']);
    repository.nearest.last.complete(_stationB);
    await _finishRefresh(tester);

    expect(find.text('> location=STATION B'), findsOneWidget);
    expect(await _cachedStation(), 'B');
  });

  testWidgets('current read failure shows NO SIGNAL with fallback off', (
    tester,
  ) async {
    final repository = _RefreshRepository();
    await _showDashboard(tester, repository, fallback: false);
    await _pullToRefresh(tester);

    repository.nearest.single.complete(_stationB);
    repository.current.single.completeError(StateError('missing A'));
    await _finishRefresh(tester);

    expect(find.text('> location=NO SIGNAL'), findsOneWidget);
    expect(repository.fallbackSettings, [false]);
  });

  testWidgets(
    'changing the setting prevents a late fallback from replacing A',
    (tester) async {
      final repository = _RefreshRepository();
      await _showDashboard(tester, repository);
      await _pullToRefresh(tester);

      repository.current.single.complete(_stationA);
      await _finishRefresh(tester);
      expect(find.text('> location=STATION A'), findsOneWidget);

      tester
          .widget<DashboardSettingsPanel>(find.byType(DashboardSettingsPanel))
          .onNearbyStationFallbackChanged(false);
      await tester.pump();
      expect(repository.fallbackSettings, [true, false]);
      expect(repository.currentCodes, ['A', 'A']);
      repository.current.last.complete(_stationA);
      repository.nearest.last.complete(_stationA);
      await _finishRefresh(tester);

      repository.nearest.first.complete(_stationB);
      await tester.pumpAndSettle();
      expect(find.text('> location=STATION A'), findsOneWidget);
      expect(find.text('> location=STATION B'), findsNothing);
      expect(await _cachedStation(), 'A');
    },
  );

  testWidgets('a setting change replaces an in-flight initial location check', (
    tester,
  ) async {
    final repository = _RefreshRepository();
    await _showDashboard(
      tester,
      repository,
      connectedAtBoot: true,
      initialReading: null,
    );
    expect(repository.fallbackSettings, [true]);

    tester
        .widget<DashboardSettingsPanel>(find.byType(DashboardSettingsPanel))
        .onNearbyStationFallbackChanged(false);
    await tester.pump();
    expect(repository.fallbackSettings, [true, false]);
    expect(repository.currentCodes, isEmpty);
    repository.nearest.last.complete(_stationA);
    await _finishRefresh(tester);

    repository.nearest.first.complete(_stationB);
    await tester.pumpAndSettle();
    expect(find.text('> location=STATION A'), findsOneWidget);
    expect(await _cachedStation(), 'A');
  });
}

const _stationA = DustReading(
  stationCode: 'A',
  stationName: 'STATION A',
  locationLabel: 'SEOUL',
  updatedAt: '2026-12-02 12:00',
  pm10: 20,
  pm25: 10,
  grade: AirGrade.clear,
);

const _stationB = DustReading(
  stationCode: 'B',
  stationName: 'STATION B',
  locationLabel: 'SEOUL',
  updatedAt: '2026-12-02 12:00',
  pm10: 25,
  pm25: 11,
  grade: AirGrade.clear,
);

Future<String?> _cachedStation() async =>
    (await const AirQualityCacheStore().loadLastReading())?.reading.stationCode;

Future<void> _showDashboard(
  WidgetTester tester,
  _RefreshRepository repository, {
  bool fallback = true,
  bool connectedAtBoot = false,
  DustReading? initialReading = _stationA,
}) async {
  var connected = connectedAtBoot;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (_) async => [connected ? 'wifi' : 'none'],
  );
  await tester.pumpWidget(
    MaterialApp(
      home: DustDashboardScreen(
        initialReading: initialReading,
        initialStandardSettings: AirQualityStandardSettings(
          useNearbyStationFallback: fallback,
        ),
        repository: repository,
      ),
    ),
  );
  await tester.pumpAndSettle();
  connected = true;
}

Future<void> _pullToRefresh(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, 180));
  await tester.pump();
}

Future<void> _finishRefresh(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

class _RefreshRepository extends Fake implements AirQualityRepository {
  final current = <Completer<DustReading>>[];
  final currentCodes = <String>[];
  final nearest = <Completer<DustReading>>[];
  final fallbackSettings = <bool>[];
  final watched = <String>[];

  @override
  Future<DustReading> fetchStation(String stationCode) {
    currentCodes.add(stationCode);
    final result = Completer<DustReading>();
    current.add(result);
    return result.future;
  }

  @override
  Future<DustReading> fetchNearestStation({
    bool preferLastKnownPosition = false,
    bool useNearbyStationFallback = false,
  }) {
    fallbackSettings.add(useNearbyStationFallback);
    final result = Completer<DustReading>();
    nearest.add(result);
    return result.future;
  }

  @override
  Stream<DustReading> watchStation(String stationCode) {
    watched.add(stationCode);
    return stationCode == 'A' ? Stream.value(_stationA) : const Stream.empty();
  }
}
