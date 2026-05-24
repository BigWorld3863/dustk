import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';

import '../data/air_quality_repository.dart';
import '../models/air_grade.dart';
import '../models/dust_reading.dart';
import '../theme/terminal_theme.dart';
import '../widgets/crt_widgets.dart';
import '../widgets/dashboard_sections.dart';

class DustDashboardScreen extends StatefulWidget {
  const DustDashboardScreen({super.key});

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
  ];

  AirQualityRepository? _repository;
  bool _locating = true;
  bool _exitDialogOpen = false;
  bool _debugMode = false;
  int _debugReadingIndex = 0;

  AirQualityRepository get _airQualityRepository {
    return _repository ??= AirQualityRepository();
  }

  Future<void> _refreshLocation() async {
    setState(() => _locating = true);
    if (Firebase.apps.isNotEmpty) {
      await _airQualityRepository.fetchFixedStation();
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 650));
    }
    if (!mounted) {
      return;
    }
    setState(() => _locating = false);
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

  @override
  Widget build(BuildContext context) {
    final stream = Firebase.apps.isEmpty
        ? Stream<DustReading>.value(_fallbackReading)
        : _airQualityRepository.watchFixedStation();

    return StreamBuilder<DustReading>(
      stream: stream,
      builder: (context, snapshot) {
        final liveReading = snapshot.hasError
            ? _noSignalReading
            : snapshot.data ?? _fallbackReading;
        final reading = _debugMode
            ? _debugReadings[_debugReadingIndex]
            : liveReading;
        final locating =
            !_debugMode &&
            (_locating || snapshot.connectionState == ConnectionState.waiting);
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
          onRefresh: _refreshLocation,
          debugMode: _debugMode,
          onCycleGrade: _cycleGrade,
          onToggleDebugMode: _toggleDebugMode,
          onSelectGrade: _selectGrade,
        ),
      ),
    );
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
              TerminalText(
                'DUSTK_KERNEL 종료 신호를 승인할까요?',
                size: 13,
                color: dim,
              ),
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

class _DashboardFrame extends StatelessWidget {
  const _DashboardFrame({
    required this.reading,
    required this.locating,
    required this.onRefresh,
    required this.debugMode,
    required this.onCycleGrade,
    required this.onToggleDebugMode,
    required this.onSelectGrade,
  });

  final DustReading reading;
  final bool locating;
  final Future<void> Function() onRefresh;
  final bool debugMode;
  final VoidCallback onCycleGrade;
  final VoidCallback onToggleDebugMode;
  final ValueChanged<AirGrade> onSelectGrade;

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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxHeight < 720;

                    return RefreshIndicator(
                      onRefresh: onRefresh,
                      color: Theme.of(context).colorScheme.primary,
                      backgroundColor: terminalBlack,
                      displacement: 24,
                      edgeOffset: 6,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          compact ? 14 : 18,
                          16,
                          18,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 36,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TerminalHeader(
                                reading: reading,
                                locating: locating,
                              ),
                              const TerminalRule(
                                label: 'KERNEL AIR QUALITY MODULE',
                              ),
                              StatusKernel(reading: reading, compact: compact),
                              const SizedBox(height: 12),
                              DustMetrics(reading: reading),
                              const SizedBox(height: 12),
                              TerminalMascot(grade: reading.grade),
                              const SizedBox(height: 12),
                              GradeCommandRow(
                                selected: reading.grade,
                                onSelected: onSelectGrade,
                              ),
                              const SizedBox(height: 12),
                              KernelLog(
                                reading: reading,
                                locating: locating,
                                debugMode: debugMode,
                                onCycle: onCycleGrade,
                                onModeToggle: onToggleDebugMode,
                              ),
                            ],
                          ),
                        ),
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
