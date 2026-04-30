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
  });

  final DustReading reading;
  final bool locating;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);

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
                locating ? 'GPS:PROBING' : 'GPS:LOCKED',
                size: 12,
                color: locating ? terminalAmber : accent,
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
    final hazard = math
        .max(reading.pm10 / 150, reading.pm25 / 75)
        .clamp(0.0, 1.0);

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
                      'STATE_KR=${grade.label}  SEVERITY=${grade.severity}/4',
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
          TerminalText(
            'HAZARD_BUS [${_bar(hazard, 28)}] ${(hazard * 100).round().toString().padLeft(3, '0')}%',
            size: 13,
            weight: FontWeight.w800,
          ),
        ],
      ),
    );
  }

  String _bar(double value, int length) {
    final filled = (value * length).round().clamp(0, length);
    return '${'█' * filled}${'░' * (length - filled)}';
  }
}

class TerminalStatusStamp extends StatelessWidget {
  const TerminalStatusStamp({super.key, required this.grade});

  final AirGrade grade;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final label = switch (grade) {
      AirGrade.clear => 'OK',
      AirGrade.normal => 'CHK',
      AirGrade.bad => 'BAD',
      AirGrade.critical => 'ERR',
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
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRect(
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                accent.withValues(alpha: 0.82),
                BlendMode.modulate,
              ),
              child: Opacity(
                opacity: 0.88,
                child: Image.asset(
                  'assets/images/sample.png',
                  width: 58,
                  height: 58,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              color: terminalBlack.withValues(alpha: 0.78),
              child: TerminalText(
                label,
                size: 11,
                color: accent,
                weight: FontWeight.w900,
                glow: true,
              ),
            ),
          ),
        ],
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
            limit: 150,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DustMetricBlock(
            title: '초미세먼지',
            keyName: 'PM2.5',
            value: reading.pm25,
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
    required this.limit,
  });

  final String title;
  final String keyName;
  final int value;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final ratio = (value / limit).clamp(0.0, 1.0);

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
              value.toString().padLeft(3, '0'),
              size: 46,
              weight: FontWeight.w900,
              glow: true,
            ),
          ),
          const SizedBox(height: 2),
          TerminalText('ug/m3', size: 12, color: dim),
          const SizedBox(height: 10),
          TerminalText(
            '[${_bar(ratio, 14)}]',
            size: 12,
            weight: FontWeight.w900,
          ),
        ],
      ),
    );
  }

  String _bar(double value, int length) {
    final filled = (value * length).round().clamp(0, length);
    return '${'▓' * filled}${'░' * (length - filled)}';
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
    required this.onCycle,
    required this.onRefresh,
  });

  final DustReading reading;
  final bool locating;
  final VoidCallback onCycle;
  final VoidCallback onRefresh;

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
            '[0001.42] gpsd: ${locating ? 'probing nearest coordinate...' : 'coordinate lock acquired'}',
            size: 12,
            color: dim,
          ),
          TerminalText(
            '[0001.56] station: ${reading.stationName}',
            size: 12,
            color: dim,
          ),
          TerminalText(
            '[0001.61] kernel: no advertisement daemon found',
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
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: 'F5 GPS_RESCAN',
                  onTap: onRefresh,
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
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: dimForTerminalColor(accent)),
          color: accent.withValues(alpha: 0.08),
        ),
        child: TerminalText(label, size: 12, weight: FontWeight.w900),
      ),
    );
  }
}
