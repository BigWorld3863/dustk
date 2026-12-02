import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';

import '../data/air_quality_cache_store.dart';
import '../data/air_quality_repository.dart';
import '../data/air_quality_standard_store.dart';
import '../data/home_widget_pin_request.dart';
import '../data/home_widget_sync.dart';
import '../data/network_status.dart';
import '../models/air_grade.dart';
import '../models/air_quality_standard.dart';
import '../models/dust_reading.dart';
import '../theme/terminal_theme.dart';
import '../widgets/crt_widgets.dart';
import '../widgets/dashboard_sections.dart';

class DustDashboardScreen extends StatefulWidget {
  const DustDashboardScreen({
    super.key,
    this.initialReading,
    this.initialStandardSettings = const AirQualityStandardSettings(),
    this.initiallyOffline = false,
    this.repository,
    this.cacheStore = const AirQualityCacheStore(),
    this.now = DateTime.now,
  }) : assert(!initiallyOffline || initialReading != null);

  final DustReading? initialReading;
  final AirQualityStandardSettings initialStandardSettings;
  final bool initiallyOffline;
  final AirQualityRepository? repository;
  final AirQualityCacheStore cacheStore;
  final DateTime Function() now;

  @override
  State<DustDashboardScreen> createState() => _DustDashboardScreenState();
}

class _DustDashboardScreenState extends State<DustDashboardScreen> {
  final DustReading _fallbackReading = const DustReading(
    pm10: 0,
    pm25: 0,
    grade: AirGrade.normal,
    stationName: 'YANGCHEON NODE',
    locationLabel: 'SEOUL / GPS PENDING',
    updatedAt: 'SYNC_WAIT',
  );
  final DustReading _noSignalReading = const DustReading(
    pm10: 0,
    pm25: 0,
    grade: AirGrade.critical,
    stationName: 'NO SIGNAL',
    locationLabel: 'NETWORK REQUIRED',
    updatedAt: 'OFFLINE',
  );
  final List<DustReading> _debugReadings = const [
    DustReading(
      pm10: 18,
      pm25: 9,
      grade: AirGrade.clear,
      stationName: 'DEBUG CLEAR NODE',
      locationLabel: 'SIMULATION MODE',
      updatedAt: 'DEBUG',
    ),
    DustReading(
      pm10: 54,
      pm25: 22,
      grade: AirGrade.normal,
      stationName: 'DEBUG NORMAL NODE',
      locationLabel: 'SIMULATION MODE',
      updatedAt: 'DEBUG',
    ),
    DustReading(
      pm10: 92,
      pm25: 48,
      grade: AirGrade.bad,
      stationName: 'DEBUG BAD NODE',
      locationLabel: 'SIMULATION MODE',
      updatedAt: 'DEBUG',
    ),
    DustReading(
      pm10: 174,
      pm25: 88,
      grade: AirGrade.critical,
      stationName: 'DEBUG CRITICAL NODE',
      locationLabel: 'SIMULATION MODE',
      updatedAt: 'DEBUG',
    ),
    DustReading(
      pm10: 38,
      pm25: 0,
      pm25Valid: false,
      grade: AirGrade.sensorError,
      stationName: 'DEBUG SENSOR NODE',
      locationLabel: 'SIMULATION MODE',
      updatedAt: 'DEBUG',
    ),
  ];

  AirQualityRepository? _repository;
  DustReading? _liveReading;
  bool _locating = true;
  bool _refreshingLive = false;
  bool _exitDialogOpen = false;
  bool _debugMode = false;
  bool _verifyingLocation = false;
  int _refreshBlinkSeed = 0;
  int _debugReadingIndex = 0;
  int _locationRequest = 0;
  bool _backgroundCorrectionStarted = false;
  DustReading? _lastHomeWidgetReading;
  late AirQualityStandardSettings _standardSettings;
  late bool _showingCachedReading;
  DateTime? _cachedObservedAt;
  bool _offlineRetryFailed = false;
  bool _savingOfflineReading = false;
  Timer? _cacheAgeTimer;
  AppLifecycleListener? _offlineLifecycle;

  AirQualityRepository get _airQualityRepository {
    return widget.repository ?? (_repository ??= AirQualityRepository());
  }

  @override
  void initState() {
    super.initState();
    _liveReading = widget.initialReading;
    _standardSettings = widget.initialStandardSettings;
    _locating = widget.initialReading == null;
    _showingCachedReading = widget.initiallyOffline;
    if (_showingCachedReading) {
      _cachedObservedAt = AirQualityCacheStore.parseAirKoreaDataTime(
        _liveReading?.dataTime,
      );
      _scheduleCacheAgeUpdate();
      _offlineLifecycle = AppLifecycleListener(onResume: _updateCacheAge);
      return;
    }

    _verifyingLocation = Firebase.apps.isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startBackgroundLocationCorrection();
    });
  }

  @override
  void dispose() {
    _stopCacheAgeUpdates();
    super.dispose();
  }

  void _scheduleCacheAgeUpdate() {
    final now = widget.now();
    final nextSlot = AirQualityCacheStore.currentRefreshSlot(
      now,
    ).add(const Duration(hours: 1));
    final observedAt = _cachedObservedAt;
    final nextUpdate =
        observedAt != null &&
            observedAt.isAfter(now) &&
            observedAt.isBefore(nextSlot)
        ? observedAt
        : nextSlot;
    _cacheAgeTimer = Timer(nextUpdate.difference(now), _updateCacheAge);
  }

  void _updateCacheAge() {
    _cacheAgeTimer?.cancel();
    setState(() {});
    _scheduleCacheAgeUpdate();
  }

  void _stopCacheAgeUpdates() {
    _cacheAgeTimer?.cancel();
    _offlineLifecycle?.dispose();
    _offlineLifecycle = null;
  }

  Future<void> _retryCachedReading() async {
    if (_refreshingLive) {
      return;
    }

    final request = ++_locationRequest;
    final useNearbyStationFallback = _standardSettings.useNearbyStationFallback;
    setState(() {
      _refreshingLive = true;
      _offlineRetryFailed = false;
    });
    try {
      if (!await const NetworkStatus().isConnected) {
        throw StateError('Network unavailable.');
      }
      if (!_isLatestLocationRequest(request)) {
        return;
      }

      final reading = await _airQualityRepository.fetchNearestStation(
        useNearbyStationFallback: useNearbyStationFallback,
      );
      if (!_isLatestLocationRequest(request)) {
        return;
      }

      _savingOfflineReading = true;
      await widget.cacheStore.saveLastReading(reading);
      if (!mounted) {
        return;
      }

      _stopCacheAgeUpdates();
      setState(() {
        _liveReading = reading;
        _showingCachedReading = false;
        _refreshingLive = false;
        _refreshBlinkSeed++;
      });
    } catch (_) {
      _offlineRetryFailed = _isLatestLocationRequest(request);
    } finally {
      _savingOfflineReading = false;
      if (mounted && _showingCachedReading) {
        setState(() => _refreshingLive = false);
      }
    }
  }

  Future<void> _refreshLocation() async {
    if (_showingCachedReading) {
      await _retryCachedReading();
      return;
    }

    final request = ++_locationRequest;
    final useNearbyStationFallback = _standardSettings.useNearbyStationFallback;
    _refreshingLive = true;
    final minimumRefresh = Future<void>.delayed(const Duration(seconds: 2));
    if (Firebase.apps.isNotEmpty) {
      try {
        if (!await const NetworkStatus().isConnected) {
          throw StateError('Network unavailable.');
        }

        final currentStationCode = _liveReading?.stationCode;
        if (currentStationCode == null || currentStationCode.isEmpty) {
          final nextReading = await _airQualityRepository.fetchNearestStation(
            useNearbyStationFallback: useNearbyStationFallback,
          );
          await minimumRefresh;
          await _applyLiveReading(nextReading, request);
        } else {
          final correctionFuture = _airQualityRepository.fetchNearestStation(
            useNearbyStationFallback: useNearbyStationFallback,
          );
          // The location lookup can fail while the current station is loading.
          correctionFuture.ignore();
          final DustReading currentReading;
          try {
            currentReading = await _airQualityRepository.fetchStation(
              currentStationCode,
            );
          } catch (_) {
            if (!useNearbyStationFallback) rethrow;

            final correctedReading = await correctionFuture;
            await minimumRefresh;
            await _applyLiveReading(correctedReading, request);
            return;
          }
          await minimumRefresh;
          await _applyLiveReading(currentReading, request);
          unawaited(_applyRefreshCorrection(correctionFuture, request));
        }
      } catch (_) {
        await minimumRefresh;
        await _applyLiveReading(_noSignalReading, request);
      }
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      await minimumRefresh;
      await _applyLiveReading(_fallbackReading, request);
    }
  }

  bool _isLatestLocationRequest(int request) =>
      mounted && request == _locationRequest;

  Future<void> _applyLiveReading(DustReading nextReading, int request) async {
    if (!_isLatestLocationRequest(request)) {
      return;
    }

    if (Firebase.apps.isNotEmpty && nextReading != _noSignalReading) {
      await widget.cacheStore.saveLastReading(nextReading);
    }

    if (!_isLatestLocationRequest(request)) {
      return;
    }

    setState(() {
      _liveReading = nextReading;
      _refreshingLive = false;
      _refreshBlinkSeed++;
      _locating = false;
      _verifyingLocation = false;
    });
  }

  Future<void> _applyRefreshCorrection(
    Future<DustReading> correctionFuture,
    int request,
  ) async {
    try {
      final correctedReading = await correctionFuture;
      if (!_isLatestLocationRequest(request) || _debugMode) {
        return;
      }

      if (!_isSameReading(_liveReading, correctedReading)) {
        await _applyLiveReading(correctedReading, request);
      } else {
        await widget.cacheStore.saveLastReading(correctedReading);
      }
    } catch (_) {
      // The visible refresh already succeeded for the current station.
    }
  }

  Future<void> _startBackgroundLocationCorrection() async {
    if (_backgroundCorrectionStarted || Firebase.apps.isEmpty) {
      return;
    }

    _backgroundCorrectionStarted = true;
    final request = _locationRequest;
    try {
      if (!await const NetworkStatus().isConnected) {
        throw StateError('Network unavailable.');
      }

      final nextReading = await _airQualityRepository.fetchNearestStation(
        useNearbyStationFallback: _standardSettings.useNearbyStationFallback,
      );
      if (!_isLatestLocationRequest(request)) {
        return;
      }
      await widget.cacheStore.saveLastReading(nextReading);
      if (!_isLatestLocationRequest(request) || _debugMode) {
        return;
      }

      final previousReading = _liveReading;
      if (!_isSameReading(previousReading, nextReading)) {
        setState(() {
          _liveReading = nextReading;
          _refreshBlinkSeed++;
          _locating = false;
          _verifyingLocation = false;
        });
      } else {
        setState(() {
          _locating = false;
          _verifyingLocation = false;
        });
      }
    } catch (_) {
      if (_isLatestLocationRequest(request)) {
        setState(() {
          _locating = false;
          _verifyingLocation = false;
        });
      }
    }
  }

  void _cycleGrade() {
    if (!_debugMode) {
      return;
    }

    setState(() {
      _debugReadingIndex = (_debugReadingIndex + 1) % _debugReadings.length;
      _locating = false;
    });
  }

  void _toggleDebugMode() {
    setState(() {
      _debugMode = !_debugMode;
      _locating = false;
    });
  }

  void _selectGrade(AirGrade grade) {
    if (!_debugMode) {
      return;
    }

    setState(() {
      _debugReadingIndex = AirGrade.values.indexOf(grade);
      _locating = false;
    });
  }

  void _setStandardMode(AirQualityStandardMode mode) {
    if (_standardSettings.mode == mode) {
      return;
    }

    final nextSettings = AirQualityStandardSettings(
      mode: mode,
      customThresholds: _standardSettings.customThresholds,
      useNearbyStationFallback: _standardSettings.useNearbyStationFallback,
    );
    setState(() {
      _standardSettings = nextSettings;
      _refreshBlinkSeed++;
    });
    unawaited(_saveStandardSettings(nextSettings));
  }

  void _setNearbyStationFallback(bool enabled) {
    if (_standardSettings.useNearbyStationFallback == enabled) {
      return;
    }

    final nextSettings = AirQualityStandardSettings(
      mode: _standardSettings.mode,
      customThresholds: _standardSettings.customThresholds,
      useNearbyStationFallback: enabled,
    );
    setState(() {
      _standardSettings = nextSettings;
    });
    unawaited(_saveStandardSettings(nextSettings));
    if (_showingCachedReading) {
      if (!_savingOfflineReading) {
        _locationRequest++;
      }
      return;
    }
    if (_liveReading != null || Firebase.apps.isNotEmpty) {
      unawaited(_refreshLocation());
    }
  }

  void _applyCustomThresholds(AirQualityThresholds thresholds) {
    final nextSettings = AirQualityStandardSettings(
      mode: AirQualityStandardMode.custom,
      customThresholds: thresholds,
      useNearbyStationFallback: _standardSettings.useNearbyStationFallback,
    );
    setState(() {
      _standardSettings = nextSettings;
      _refreshBlinkSeed++;
    });
    unawaited(_saveStandardSettings(nextSettings));
  }

  DustReading _applyStandard(DustReading reading) {
    if (_debugMode || reading.stationCode.isEmpty) {
      return reading;
    }

    final grade = _standardSettings.activeThresholds.gradeFor(
      pm10: reading.pm10,
      pm25: reading.pm25,
      pm10Valid: reading.pm10Valid,
      pm25Valid: reading.pm25Valid,
    );
    return grade == reading.grade ? reading : reading.copyWith(grade: grade);
  }

  Future<void> _saveStandardSettings(
    AirQualityStandardSettings settings,
  ) async {
    try {
      await const AirQualityStandardStore().save(settings);
    } catch (_) {
      // The active in-memory standard remains usable for this session.
    }
  }

  Future<bool> _requestHomeWidgetPin() {
    return const HomeWidgetPinRequest().requestPin();
  }

  @override
  Widget build(BuildContext context) {
    final stationCode = _liveReading?.stationCode;
    final stream =
        _showingCachedReading ||
            Firebase.apps.isEmpty ||
            stationCode == null ||
            stationCode.isEmpty
        ? null
        : _airQualityRepository.watchStation(stationCode);

    return StreamBuilder<DustReading>(
      stream: stream,
      initialData: widget.initialReading,
      builder: (context, snapshot) {
        final snapshotReading = snapshot.hasError
            ? _liveReading ?? _noSignalReading
            : snapshot.data ?? _fallbackReading;
        final hasCurrentSnapshot =
            stream != null &&
            snapshot.connectionState != ConnectionState.waiting &&
            snapshot.hasData &&
            snapshotReading.stationCode == stationCode;
        if (!_refreshingLive && hasCurrentSnapshot) {
          final previousReading = _liveReading;
          _liveReading = snapshotReading;
          if (!_isSameReading(previousReading, snapshotReading)) {
            widget.cacheStore.saveLastReading(snapshotReading).ignore();
          }
        }
        final liveReading = _liveReading ?? snapshotReading;
        final rawReading = _debugMode
            ? _debugReadings[_debugReadingIndex]
            : liveReading;
        final reading = _applyStandard(rawReading);
        if (!_debugMode && !_showingCachedReading) {
          _syncHomeWidget(reading);
        }
        final locating =
            !_debugMode &&
            _locating &&
            snapshot.connectionState == ConnectionState.waiting;
        return _buildThemedDashboard(context, reading, locating);
      },
    );
  }

  Widget _buildThemedDashboard(
    BuildContext context,
    DustReading reading,
    bool locating,
  ) {
    final accent = colorForAirGrade(reading.grade);
    final observedAt = _cachedObservedAt;
    final now = widget.now();
    final isFresh =
        observedAt != null &&
        !observedAt.isAfter(now) &&
        !observedAt.isBefore(AirQualityCacheStore.currentMeasurementSlot(now));

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(primary: accent),
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (_, _) => _handleBackPressed(accent),
        child: _DashboardFrame(
          reading: reading,
          locating: locating,
          verifyingLocation: !_debugMode && _verifyingLocation,
          offlineStatus: _showingCachedReading
              ? (isFresh ? 'OFFLINE / CACHED' : 'OFFLINE / STALE')
              : null,
          observedAt: _showingCachedReading
              ? observedAt?.toString().substring(0, 16) ?? 'UNKNOWN'
              : null,
          offlineRetry: _showingCachedReading
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_offlineRetryFailed) ...[
                      const TerminalText(
                        '관측값을 갱신하지 못했습니다.',
                        size: 12,
                        color: terminalAmber,
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_refreshingLive)
                      const TerminalText('RETRYING...', size: 12)
                    else
                      SizedBox(
                        width: 88,
                        child: TerminalActionButton(
                          label: 'RETRY',
                          onTap: _refreshLocation,
                        ),
                      ),
                  ],
                )
              : null,
          onRefresh: _refreshLocation,
          debugMode: _debugMode,
          refreshBlinkSeed: _refreshBlinkSeed,
          onCycleGrade: _cycleGrade,
          onToggleDebugMode: _toggleDebugMode,
          onSelectGrade: _selectGrade,
          standardSettings: _standardSettings,
          onStandardModeChanged: _setStandardMode,
          onCustomThresholdsApplied: _applyCustomThresholds,
          onNearbyStationFallbackChanged: _setNearbyStationFallback,
          onHomeWidgetPinRequested: _requestHomeWidgetPin,
        ),
      ),
    );
  }

  bool _isSameReading(DustReading? first, DustReading second) {
    return first?.stationCode == second.stationCode &&
        first?.pm10 == second.pm10 &&
        first?.pm25 == second.pm25 &&
        first?.pm10Valid == second.pm10Valid &&
        first?.pm25Valid == second.pm25Valid &&
        first?.pm10Status == second.pm10Status &&
        first?.pm25Status == second.pm25Status &&
        first?.dataTime == second.dataTime &&
        first?.backendConfirmedAt == second.backendConfirmedAt &&
        first?.grade == second.grade;
  }

  void _syncHomeWidget(DustReading reading) {
    if (_isSameReading(_lastHomeWidgetReading, reading)) {
      return;
    }

    _lastHomeWidgetReading = reading;
    unawaited(const HomeWidgetSync().updateReading(reading));
  }

  Future<void> _handleBackPressed(Color accent) async {
    if (_exitDialogOpen) {
      await SystemNavigator.pop();
      return;
    }

    _exitDialogOpen = true;
    try {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'exit',
        barrierColor: Colors.black.withValues(alpha: 0.54),
        pageBuilder: (context, _, _) => _ExitConfirmDialog(accent: accent),
      );
    } finally {
      _exitDialogOpen = false;
    }
  }
}

class _ExitConfirmDialog extends StatefulWidget {
  const _ExitConfirmDialog({required this.accent});

  final Color accent;

  @override
  State<_ExitConfirmDialog> createState() => _ExitConfirmDialogState();
}

class _ExitConfirmDialogState extends State<_ExitConfirmDialog> {
  bool _closingFromButton = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final dim = dimForTerminalColor(accent);

    return PopScope<void>(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_closingFromButton) {
          SystemNavigator.pop();
        }
      },
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _ExitDialogPanel(
                accent: accent,
                dim: dim,
                onCancel: () {
                  _closingFromButton = true;
                  Navigator.of(context, rootNavigator: true).pop();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExitDialogPanel extends StatelessWidget {
  const _ExitDialogPanel({
    required this.accent,
    required this.dim,
    required this.onCancel,
  });

  final Color accent;
  final Color dim;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(primary: accent),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: terminalBlack,
          border: Border.all(color: accent, width: 1.5),
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(color: accent.withValues(alpha: 0.18), blurRadius: 20),
          ],
        ),
        child: TerminalPanel(
          emphasis: true,
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TerminalText(
                      'TERMINATE SESSION?',
                      size: 16,
                      color: accent,
                      weight: FontWeight.w900,
                      glow: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const TerminalLine(),
              const SizedBox(height: 12),
              TerminalText('DUSTK_KERNEL 종료 신호를 승인할까요?', size: 13, color: dim),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ExitDialogButton(
                      label: 'CANCEL',
                      color: dim,
                      onTap: onCancel,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ExitDialogButton(
                      label: 'EXIT',
                      color: accent,
                      glow: true,
                      onTap: SystemNavigator.pop,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExitDialogButton extends StatelessWidget {
  const _ExitDialogButton({
    required this.label,
    required this.color,
    required this.onTap,
    this.glow = false,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: glow ? 0.16 : 0.06),
          border: Border.all(color: color.withValues(alpha: 0.86)),
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.18),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: TerminalText(
          label,
          size: 12,
          color: color,
          weight: FontWeight.w900,
          glow: glow,
        ),
      ),
    );
  }
}

class _RefreshBlinkOverlay extends StatefulWidget {
  const _RefreshBlinkOverlay({required this.seed});

  final int seed;

  @override
  State<_RefreshBlinkOverlay> createState() => _RefreshBlinkOverlayState();
}

class _RefreshBlinkOverlayState extends State<_RefreshBlinkOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _opacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0,
          end: 0.13,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 34,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.13,
          end: 0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 66,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant _RefreshBlinkOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.seed != oldWidget.seed && widget.seed > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _opacity,
        builder: (context, _) {
          return ColoredBox(color: accent.withValues(alpha: _opacity.value));
        },
      ),
    );
  }
}

class _DashboardFrame extends StatefulWidget {
  const _DashboardFrame({
    required this.reading,
    required this.locating,
    required this.verifyingLocation,
    required this.offlineStatus,
    required this.observedAt,
    required this.offlineRetry,
    required this.onRefresh,
    required this.debugMode,
    required this.refreshBlinkSeed,
    required this.onCycleGrade,
    required this.onToggleDebugMode,
    required this.onSelectGrade,
    required this.standardSettings,
    required this.onStandardModeChanged,
    required this.onCustomThresholdsApplied,
    required this.onNearbyStationFallbackChanged,
    required this.onHomeWidgetPinRequested,
  });

  final DustReading reading;
  final bool locating;
  final bool verifyingLocation;
  final String? offlineStatus;
  final String? observedAt;
  final Widget? offlineRetry;
  final Future<void> Function() onRefresh;
  final bool debugMode;
  final int refreshBlinkSeed;
  final VoidCallback onCycleGrade;
  final VoidCallback onToggleDebugMode;
  final ValueChanged<AirGrade> onSelectGrade;
  final AirQualityStandardSettings standardSettings;
  final ValueChanged<AirQualityStandardMode> onStandardModeChanged;
  final ValueChanged<AirQualityThresholds> onCustomThresholdsApplied;
  final ValueChanged<bool> onNearbyStationFallbackChanged;
  final Future<bool> Function() onHomeWidgetPinRequested;

  @override
  State<_DashboardFrame> createState() => _DashboardFrameState();
}

class _DashboardFrameState extends State<_DashboardFrame> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: CrtBackdrop()),
          Positioned.fill(
            child: _RefreshBlinkOverlay(seed: widget.refreshBlinkSeed),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CrtGlass(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxHeight < 720;

                    return _CancelablePullRefresh(
                      onRefresh: widget.onRefresh,
                      scrollController: _scrollController,
                      child: ListView(
                        controller: _scrollController,
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          compact ? 14 : 18,
                          16,
                          18,
                        ),
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight - 36,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TerminalHeader(
                                  reading: widget.reading,
                                  locating: widget.locating,
                                  verifyingLocation: widget.verifyingLocation,
                                  offlineStatus: widget.offlineStatus,
                                  observedAt: widget.observedAt,
                                  offlineRetry: widget.offlineRetry,
                                ),
                                const TerminalRule(
                                  label: 'KERNEL AIR QUALITY MODULE',
                                ),
                                StatusKernel(
                                  reading: widget.reading,
                                  compact: compact,
                                ),
                                const SizedBox(height: 12),
                                DustMetrics(reading: widget.reading),
                                const SizedBox(height: 12),
                                TerminalMascot(grade: widget.reading.grade),
                                if (kDebugMode &&
                                    widget.offlineStatus == null) ...[
                                  const SizedBox(height: 12),
                                  GradeCommandRow(
                                    selected: widget.reading.grade,
                                    onSelected: widget.onSelectGrade,
                                  ),
                                  const SizedBox(height: 12),
                                  KernelLog(
                                    reading: widget.reading,
                                    locating: widget.locating,
                                    debugMode: widget.debugMode,
                                    onCycle: widget.onCycleGrade,
                                    onModeToggle: widget.onToggleDebugMode,
                                  ),
                                ],
                                const SizedBox(height: 12),
                                DashboardSettingsPanel(
                                  settings: widget.standardSettings,
                                  onModeChanged: widget.onStandardModeChanged,
                                  onCustomApplied:
                                      widget.onCustomThresholdsApplied,
                                  onNearbyStationFallbackChanged:
                                      widget.onNearbyStationFallbackChanged,
                                  onHomeWidgetPinRequested:
                                      widget.onHomeWidgetPinRequested,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const Positioned.fill(child: CrtOverlay()),
        ],
      ),
    );
  }
}

class _CancelablePullRefresh extends StatefulWidget {
  const _CancelablePullRefresh({
    required this.child,
    required this.onRefresh,
    required this.scrollController,
  });

  final Widget child;
  final Future<void> Function() onRefresh;
  final ScrollController scrollController;

  @override
  State<_CancelablePullRefresh> createState() => _CancelablePullRefreshState();
}

class _CancelablePullRefreshState extends State<_CancelablePullRefresh> {
  static const double _triggerDistance = 64;

  double _pullDistance = 0;
  bool _refreshing = false;

  bool get _atTop {
    if (!widget.scrollController.hasClients) {
      return true;
    }

    return widget.scrollController.position.pixels <= 0;
  }

  Future<void> _finishPull() async {
    final shouldRefresh = _pullDistance >= _triggerDistance && !_refreshing;
    setState(() => _pullDistance = 0);

    if (!shouldRefresh) {
      return;
    }

    setState(() => _refreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (_refreshing) {
      return;
    }

    if (_atTop && event.delta.dy > 0) {
      setState(() {
        _pullDistance = (_pullDistance + event.delta.dy * 0.55).clamp(
          0,
          _triggerDistance,
        );
      });
      return;
    }

    if (_pullDistance > 0 && event.delta.dy < 0) {
      setState(() {
        _pullDistance = (_pullDistance + event.delta.dy * 0.9).clamp(
          0,
          _triggerDistance,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_pullDistance / _triggerDistance).clamp(0.0, 1.0);
    final indicatorVisible = _pullDistance > 1 || _refreshing;

    return Listener(
      onPointerMove: _handlePointerMove,
      onPointerUp: (_) => _finishPull(),
      onPointerCancel: (_) => _finishPull(),
      child: Stack(
        children: [
          AbsorbPointer(
            absorbing: _pullDistance > 0 || _refreshing,
            child: widget.child,
          ),
          Positioned(
            top: 8 + (_refreshing ? 24 : 24 * progress),
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: indicatorVisible ? 1 : 0,
                duration: const Duration(milliseconds: 90),
                child: _PullRefreshIndicator(
                  progress: _refreshing ? 1 : progress,
                  refreshing: _refreshing,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PullRefreshIndicator extends StatelessWidget {
  const _PullRefreshIndicator({
    required this.progress,
    required this.refreshing,
  });

  final double progress;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Center(
      child: RefreshProgressIndicator(
        value: refreshing ? null : progress,
        color: accent,
        backgroundColor: terminalBlack,
        strokeWidth: 2.4,
      ),
    );
  }
}
