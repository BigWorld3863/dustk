import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/air_grade.dart';
import '../models/dust_reading.dart';
import '../theme/terminal_theme.dart';
import 'crt_widgets.dart';

class TerminalHeader extends StatelessWidget {
  const TerminalHeader({
    super.key,
    required this.reading,
    required this.locating,
    required this.verifyingLocation,
  });

  final DustReading reading;
  final bool locating;
  final bool verifyingLocation;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final gpsStatus = locating
        ? 'GPS:PROBING'
        : verifyingLocation
        ? 'GPS:VERIFYING'
        : 'GPS:LOCKED';
    final gpsColor = locating || verifyingLocation ? terminalAmber : accent;

    return TerminalPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalText(
                  'DUSTK FIELD MONITOR',
                  size: 18,
                  color: accent,
                  weight: FontWeight.w900,
                  glow: true,
                ),
              ),
              TerminalText(
                gpsStatus,
                size: 12,
                color: gpsColor,
                weight: FontWeight.w800,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TerminalText(
            '> read /proc/dustk/current_state',
            size: 12,
            color: dim,
          ),
          const SizedBox(height: 4),
          TerminalText(
            '> mount ${reading.stationName}  update=${reading.updatedAt}',
            size: 12,
            color: dim,
          ),
        ],
      ),
    );
  }
}

class TerminalRule extends StatelessWidget {
  const TerminalRule({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Expanded(child: TerminalLine()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TerminalText(label, size: 11, color: dim),
          ),
          const Expanded(child: TerminalLine()),
        ],
      ),
    );
  }
}

class StatusKernel extends StatelessWidget {
  const StatusKernel({super.key, required this.reading, required this.compact});

  final DustReading reading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final grade = reading.grade;
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final pm10Ratio = reading.pm10Valid ? reading.pm10 / 150 : 0.0;
    final pm25Ratio = reading.pm25Valid ? reading.pm25 / 75 : 0.0;
    final hazard = math.max(pm10Ratio, pm25Ratio).clamp(0.0, 1.0);

    return TerminalPanel(
      emphasis: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TerminalText(
                      '/proc/dustk/current_state',
                      size: 12,
                      color: dim,
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: TerminalText(
                        grade.kernelState,
                        size: compact ? 34 : 42,
                        color: accent,
                        weight: FontWeight.w900,
                        glow: true,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TerminalText(
                      'STATE_KR=${grade.stateLabel}',
                      size: 13,
                      color: accent,
                      weight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              TerminalStatusStamp(grade: grade),
            ],
          ),
          const SizedBox(height: 14),
          TerminalHazardBar(value: hazard),
        ],
      ),
    );
  }
}

class TerminalHazardBar extends StatelessWidget {
  const TerminalHazardBar({
    super.key,
    required this.value,
    this.label = 'HAZARD_BUS',
    this.height = 18,
    this.headerGap = 8,
  });

  final double value;
  final String label;
  final double height;
  final double headerGap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final clampedValue = value.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clampedValue),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        final percent = (animatedValue * 100).round().toString().padLeft(
          3,
          '0',
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TerminalText(label, size: 12, weight: FontWeight.w900),
                const SizedBox(width: 8),
                Expanded(child: TerminalLine()),
                const SizedBox(width: 8),
                TerminalText(
                  '$percent%',
                  size: 12,
                  color: accent,
                  weight: FontWeight.w900,
                  glow: true,
                ),
              ],
            ),
            SizedBox(height: headerGap),
            LayoutBuilder(
              builder: (context, constraints) {
                final fillWidth = constraints.maxWidth * animatedValue;

                return Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: terminalBlack.withValues(alpha: 0.5),
                    border: Border.all(color: dim),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.12),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        width: fillWidth,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.72),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.46),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: TerminalBarPainter(color: accent),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class TerminalBarPainter extends CustomPainter {
  TerminalBarPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final tickPaint = Paint()
      ..color = color.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (var x = 8.0; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), tickPaint);
    }

    final scanPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..strokeWidth = 1;
    for (var y = 3.0; y < size.height; y += 5) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scanPaint);
    }
  }

  @override
  bool shouldRepaint(covariant TerminalBarPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class TerminalStatusStamp extends StatelessWidget {
  const TerminalStatusStamp({super.key, required this.grade});

  final AirGrade grade;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final assetPath = switch (grade) {
      AirGrade.clear => 'assets/images/icon_01.png',
      AirGrade.normal => 'assets/images/icon_02.png',
      AirGrade.bad => 'assets/images/icon_03.png',
      AirGrade.critical => 'assets/images/icon_04.png',
      AirGrade.sensorError => 'assets/images/icon_05.png',
    };

    return Container(
      width: 74,
      height: 74,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: accent, width: 2),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.22), blurRadius: 16),
        ],
      ),
      child: ClipRect(
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(
            accent.withValues(alpha: 0.92),
            BlendMode.modulate,
          ),
          child: Opacity(
            opacity: 0.96,
            child: Image.asset(
              assetPath,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
      ),
    );
  }
}

class DustMetrics extends StatelessWidget {
  const DustMetrics({super.key, required this.reading});

  final DustReading reading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: DustMetricBlock(
            title: '미세먼지',
            keyName: 'PM10',
            value: reading.pm10,
            valid: reading.pm10Valid,
            limit: 150,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DustMetricBlock(
            title: '초미세먼지',
            keyName: 'PM2.5',
            value: reading.pm25,
            valid: reading.pm25Valid,
            limit: 75,
          ),
        ),
      ],
    );
  }
}

class DustMetricBlock extends StatelessWidget {
  const DustMetricBlock({
    super.key,
    required this.title,
    required this.keyName,
    required this.value,
    required this.valid,
    required this.limit,
  });

  final String title;
  final String keyName;
  final int value;
  final bool valid;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final ratio = valid ? (value / limit).clamp(0.0, 1.0) : 0.0;

    return TerminalPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalText(
                  title,
                  size: 12,
                  color: dim,
                  weight: FontWeight.w800,
                ),
              ),
              TerminalText(
                keyName,
                size: 12,
                color: Theme.of(context).colorScheme.primary,
                weight: FontWeight.w900,
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: TerminalText(
              valid ? value.toString().padLeft(3, '0') : '???',
              size: 46,
              weight: FontWeight.w900,
              glow: true,
            ),
          ),
          const SizedBox(height: 2),
          TerminalText('ug/m3', size: 12, color: dim),
          const SizedBox(height: 10),
          TerminalHazardBar(
            value: ratio,
            label: '${keyName}_BUS',
            height: 14,
            headerGap: 6,
          ),
        ],
      ),
    );
  }
}

class TerminalMascot extends StatelessWidget {
  const TerminalMascot({super.key, required this.grade});

  final AirGrade grade;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);

    return TerminalPanel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalText(
            _asciiMascot(grade),
            size: 11,
            height: 1.05,
            weight: FontWeight.w800,
            color: accent,
            glow: true,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TerminalText(
                  'PROC_MASCOT',
                  size: 12,
                  color: dim,
                  weight: FontWeight.w800,
                ),
                const SizedBox(height: 8),
                TerminalText(grade.mascotLine, size: 13),
                const SizedBox(height: 6),
                TerminalText(
                  'ACTION=${grade.recommendation}',
                  size: 12,
                  color: grade == AirGrade.critical ? accent : dim,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _asciiMascot(AirGrade grade) => switch (grade) {
    AirGrade.clear =>
      r'''
 \^o^/
  [O]
  / \
''',
    AirGrade.normal =>
      r'''
  -_-
 |[o]|
  | |
''',
    AirGrade.sensorError =>
      r'''
  -_-
 |[?]|
  | |
''',
    AirGrade.bad =>
      r'''
  >_<
 /[*]\
  / \
''',
    AirGrade.critical =>
      r'''
  x_x
 /[X]\
 _/ \_
''',
  };
}

class GradeCommandRow extends StatelessWidget {
  const GradeCommandRow({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final AirGrade selected;
  final ValueChanged<AirGrade> onSelected;

  @override
  Widget build(BuildContext context) {
    return TerminalPanel(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          for (final grade in AirGrade.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: TerminalCommandButton(
                  label: grade.label,
                  selected: grade == selected,
                  onTap: () => onSelected(grade),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TerminalCommandButton extends StatelessWidget {
  const TerminalCommandButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final faint = faintForTerminalColor(accent);

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.18) : Colors.transparent,
          border: Border.all(color: selected ? accent : faint),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: TerminalText(
            selected ? '>$label<' : label,
            size: 12,
            color: selected ? accent : dim,
            weight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class KernelLog extends StatelessWidget {
  const KernelLog({
    super.key,
    required this.reading,
    required this.locating,
    required this.debugMode,
    required this.onCycle,
    required this.onModeToggle,
  });

  final DustReading reading;
  final bool locating;
  final bool debugMode;
  final VoidCallback onCycle;
  final VoidCallback onModeToggle;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);

    return TerminalPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TerminalText(
            'FIELD LOG',
            size: 12,
            weight: FontWeight.w900,
            glow: true,
          ),
          const SizedBox(height: 8),
          TerminalText(
            '[0001.42] mode: ${debugMode ? 'debug simulation active' : 'live firestore feed'}',
            size: 12,
            color: dim,
          ),
          TerminalText(
            '[0001.56] station: ${reading.stationName}',
            size: 12,
            color: dim,
          ),
          TerminalText(
            '[0001.61] kernel: ${debugMode ? 'cycle_state enabled' : 'cycle_state locked'}',
            size: 12,
            color: dim,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: 'F1 CYCLE_STATE',
                  onTap: onCycle,
                  enabled: debugMode,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: debugMode ? 'F5 LIVE_MODE' : 'F5 DEBUG_MODE',
                  onTap: onModeToggle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TerminalActionButton extends StatelessWidget {
  const TerminalActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final color = enabled ? accent : dim;

    return InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: color),
          color: color.withValues(alpha: enabled ? 0.08 : 0.03),
        ),
        child: TerminalText(
          enabled ? label : '${label}_LOCK',
          size: 12,
          color: color,
          weight: FontWeight.w900,
        ),
      ),
    );
  }
}
