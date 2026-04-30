import 'package:flutter/material.dart';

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
  final List<DustReading> _demoReadings = const [
    DustReading(
      pm10: 18,
      pm25: 9,
      grade: AirGrade.clear,
      stationName: 'GANGNAM-ROAD NODE',
      locationLabel: 'AUTO GPS PENDING',
      updatedAt: '00:42:17',
    ),
    DustReading(
      pm10: 54,
      pm25: 22,
      grade: AirGrade.normal,
      stationName: 'GANGNAM-ROAD NODE',
      locationLabel: 'AUTO GPS PENDING',
      updatedAt: '00:42:17',
    ),
    DustReading(
      pm10: 92,
      pm25: 48,
      grade: AirGrade.bad,
      stationName: 'GANGNAM-ROAD NODE',
      locationLabel: 'AUTO GPS PENDING',
      updatedAt: '00:42:17',
    ),
    DustReading(
      pm10: 174,
      pm25: 88,
      grade: AirGrade.critical,
      stationName: 'GANGNAM-ROAD NODE',
      locationLabel: 'AUTO GPS PENDING',
      updatedAt: '00:42:17',
    ),
  ];

  int _readingIndex = 2;
  bool _locating = true;

  DustReading get _reading => _demoReadings[_readingIndex];

  void _cycleGrade() {
    setState(() {
      _readingIndex = (_readingIndex + 1) % _demoReadings.length;
      _locating = false;
    });
  }

  Future<void> _refreshLocation() async {
    setState(() => _locating = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) {
      return;
    }
    setState(() => _locating = false);
  }

  void _selectGrade(AirGrade grade) {
    setState(() {
      _readingIndex = AirGrade.values.indexOf(grade);
      _locating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reading = _reading;
    final accent = colorForAirGrade(reading.grade);
    final themedDashboard = Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(primary: accent),
      ),
      child: _DashboardFrame(
        reading: reading,
        locating: _locating,
        onRefresh: _refreshLocation,
        onCycleGrade: _cycleGrade,
        onSelectGrade: _selectGrade,
      ),
    );

    return themedDashboard;
  }
}

class _DashboardFrame extends StatelessWidget {
  const _DashboardFrame({
    required this.reading,
    required this.locating,
    required this.onRefresh,
    required this.onCycleGrade,
    required this.onSelectGrade,
  });

  final DustReading reading;
  final bool locating;
  final Future<void> Function() onRefresh;
  final VoidCallback onCycleGrade;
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
                                onCycle: onCycleGrade,
                                onRefresh: onRefresh,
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
