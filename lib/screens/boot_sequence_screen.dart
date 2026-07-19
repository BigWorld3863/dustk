import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/air_quality_cache_store.dart';
import '../data/air_quality_repository.dart';
import '../data/air_quality_standard_store.dart';
import '../data/network_status.dart';
import '../models/air_grade.dart';
import '../models/air_quality_standard.dart';
import '../models/dust_reading.dart';
import '../theme/terminal_theme.dart';
import '../widgets/crt_widgets.dart';
import 'dust_dashboard_screen.dart';

class BootSequenceScreen extends StatefulWidget {
  const BootSequenceScreen({super.key});

  @override
  State<BootSequenceScreen> createState() => _BootSequenceScreenState();
}

class _BootSequenceScreenState extends State<BootSequenceScreen> {
  static const _bootCommand = '> boot /dev/dust-sensor --kor';

  String _typedCommand = '';
  bool _showSensorLog = false;
  bool _showKernelLog = false;
  bool _bootComplete = false;
  bool _bootFailed = false;
  bool _booting = false;
  bool _readyToTransition = false;
  DustReading? _initialReading;
  AirQualityStandardSettings _initialStandardSettings =
      const AirQualityStandardSettings();

  @override
  void initState() {
    super.initState();
    _startBoot();
  }

  void _startBoot() {
    if (_booting) {
      return;
    }

    setState(() {
      _typedCommand = '';
      _showSensorLog = false;
      _showKernelLog = false;
      _bootComplete = false;
      _bootFailed = false;
      _readyToTransition = false;
    });
    unawaited(_runBootAnimation());
    unawaited(_completeWhenReady());
  }

  Future<void> _runBootAnimation() async {
    await Future<void>.delayed(const Duration(milliseconds: 90));
    for (var i = 0; i <= _bootCommand.length; i++) {
      if (!mounted) {
        return;
      }
      if (_readyToTransition) {
        return;
      }
      setState(() => _typedCommand = _bootCommand.substring(0, i));
      await Future<void>.delayed(const Duration(milliseconds: 12));
    }
  }

  Future<void> _completeWhenReady() async {
    _booting = true;
    final minimumBoot = Future<void>.delayed(
      const Duration(milliseconds: 1500),
    );
    final standardFuture = const AirQualityStandardStore().load();
    final standardSettings = await standardFuture;
    final initialReading = await _loadInitialReading(standardSettings);
    await minimumBoot;
    if (!mounted) {
      return;
    }
    _booting = false;
    setState(() {
      _readyToTransition = true;
      _typedCommand = _bootCommand;
    });
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) {
      return;
    }

    if (initialReading == null) {
      setState(() {
        _bootFailed = true;
        _showSensorLog = true;
      });
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted) {
        return;
      }
      setState(() => _showKernelLog = true);
      return;
    }

    setState(() {
      _initialReading = initialReading;
      _initialStandardSettings = standardSettings;
      _showSensorLog = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) {
      return;
    }
    setState(() => _showKernelLog = true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) {
      return;
    }
    setState(() => _bootComplete = true);
  }

  Future<DustReading?> _loadInitialReading(
    AirQualityStandardSettings settings,
  ) async {
    try {
      if (Firebase.apps.isEmpty) {
        return _fallbackReading;
      }

      if (!await const NetworkStatus().isConnected) {
        return null;
      }

      final cached = await const AirQualityCacheStore().loadLastReading();
      if (cached != null &&
          cached.isFreshAt(DateTime.now()) &&
          (!settings.useNearbyStationFallback ||
              _isCompleteReading(cached.reading))) {
        return cached.reading;
      }

      final reading = await AirQualityRepository().fetchNearestStation(
        preferLastKnownPosition: true,
        useNearbyStationFallback: settings.useNearbyStationFallback,
      );
      await const AirQualityCacheStore().saveLastReading(reading);
      return reading;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 140),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _bootComplete
          ? DustDashboardScreen(
              key: const ValueKey('dashboard'),
              initialReading: _initialReading,
              initialStandardSettings: _initialStandardSettings,
            )
          : _BootTerminalFrame(
              key: const ValueKey('boot'),
              typedCommand: _typedCommand,
              showSensorLog: _showSensorLog,
              showKernelLog: _showKernelLog,
              bootFailed: _bootFailed,
              onRetry: _startBoot,
              cursor: _cursor,
            ),
      transitionBuilder: (child, animation) {
        return CrtBootTransition(animation: animation, child: child);
      },
    );
  }
}

bool _isCompleteReading(DustReading reading) {
  return reading.pm10Valid && reading.pm25Valid;
}

const _fallbackReading = DustReading(
  pm10: 0,
  pm25: 0,
  grade: AirGrade.normal,
  stationName: 'YANGCHEON NODE',
  locationLabel: 'SEOUL / GPS PENDING',
  updatedAt: 'SYNC_WAIT',
);

class _BootTerminalFrame extends StatelessWidget {
  const _BootTerminalFrame({
    super.key,
    required this.typedCommand,
    required this.showSensorLog,
    required this.showKernelLog,
    required this.bootFailed,
    required this.onRetry,
    required this.cursor,
  });

  final String typedCommand;
  final bool showSensorLog;
  final bool showKernelLog;
  final bool bootFailed;
  final VoidCallback onRetry;
  final String cursor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: CrtBackdrop()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CrtGlass(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const TerminalText(
                        'DUSTK AIR-KERNEL v0.1.0',
                        size: 19,
                        weight: FontWeight.w900,
                        glow: true,
                      ),
                      const SizedBox(height: 12),
                      TerminalText(
                        '$typedCommand$cursor',
                        size: 13,
                        weight: FontWeight.w800,
                        glow: true,
                      ),
                      const SizedBox(height: 18),
                      if (showSensorLog)
                        TerminalText(
                          bootFailed
                              ? '[ FAIL ] sensor signal lost'
                              : '[ OK ] sensor bus mounted',
                          size: 12,
                          color: terminalDim,
                        ),
                      if (showKernelLog)
                        TerminalText(
                          bootFailed
                              ? '[ FAIL ] data relay unstable'
                              : '[ OK ] location scanner linked',
                          size: 12,
                          color: terminalDim,
                        ),
                      const Spacer(),
                      if (bootFailed) ...[
                        const TerminalText(
                          '네트워크 및 위치 권한 확인 후 재시도하세요.',
                          size: 13,
                          color: terminalDim,
                          weight: FontWeight.w800,
                        ),
                        const SizedBox(height: 12),
                        _BootRetryButton(onTap: onRetry),
                      ] else
                        const TerminalText(
                          'INITIALIZING FIELD MONITOR...',
                          size: 12,
                          color: terminalDim,
                        ),
                    ],
                  ),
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

class _BootRetryButton extends StatelessWidget {
  const _BootRetryButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: terminalDim),
            color: terminalDim.withValues(alpha: 0.08),
          ),
          child: const TerminalText(
            'RETRY',
            size: 12,
            color: terminalDim,
            weight: FontWeight.w900,
            glow: true,
          ),
        ),
      ),
    );
  }
}

extension on _BootSequenceScreenState {
  String get _cursor {
    final blinkOn = DateTime.now().millisecondsSinceEpoch ~/ 250 % 2 == 0;
    return blinkOn ? '_' : ' ';
  }
}
