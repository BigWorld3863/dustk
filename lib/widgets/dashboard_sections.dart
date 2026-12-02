import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/air_grade.dart';
import '../models/air_quality_standard.dart';
import '../models/dust_reading.dart';
import '../theme/terminal_theme.dart';
import 'crt_widgets.dart';

class TerminalHeader extends StatelessWidget {
  const TerminalHeader({
    super.key,
    required this.reading,
    required this.locating,
    required this.verifyingLocation,
    this.offlineStatus,
    this.observedAt,
    this.offlineRetry,
  });

  final DustReading reading;
  final bool locating;
  final bool verifyingLocation;
  final String? offlineStatus;
  final String? observedAt;
  final Widget? offlineRetry;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final gpsStatus = locating
        ? 'GPS:PROBING'
        : verifyingLocation
        ? 'GPS:VERIFYING'
        : 'GPS:LOCKED';
    final statusColor = offlineStatus != null || locating || verifyingLocation
        ? terminalAmber
        : accent;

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
                offlineStatus ?? gpsStatus,
                size: 12,
                color: statusColor,
                weight: FontWeight.w800,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TerminalText(
            '> location=${reading.stationName}',
            size: 13,
            color: dim,
          ),
          const SizedBox(height: 4),
          TerminalText(
            observedAt == null
                ? '> update=${reading.displayUpdatedAt}'
                : 'OBSERVED $observedAt',
            size: 13,
            color: dim,
          ),
          if (offlineRetry case final retry?) ...[
            const SizedBox(height: 8),
            retry,
          ],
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
                      'STATE_KR=${reading.sensorStateLabel}',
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

class DashboardSettingsPanel extends StatefulWidget {
  const DashboardSettingsPanel({
    super.key,
    required this.settings,
    required this.onModeChanged,
    required this.onCustomApplied,
    required this.onNearbyStationFallbackChanged,
    required this.onHomeWidgetPinRequested,
  });

  final AirQualityStandardSettings settings;
  final ValueChanged<AirQualityStandardMode> onModeChanged;
  final ValueChanged<AirQualityThresholds> onCustomApplied;
  final ValueChanged<bool> onNearbyStationFallbackChanged;
  final Future<bool> Function() onHomeWidgetPinRequested;

  @override
  State<DashboardSettingsPanel> createState() => _DashboardSettingsPanelState();
}

class _DashboardSettingsPanelState extends State<DashboardSettingsPanel> {
  final GlobalKey _customEditorKey = GlobalKey();
  late final TextEditingController _pm10GoodController;
  late final TextEditingController _pm10NormalController;
  late final TextEditingController _pm10BadController;
  late final TextEditingController _pm25GoodController;
  late final TextEditingController _pm25NormalController;
  late final TextEditingController _pm25BadController;

  bool _expanded = false;
  bool _hasValidationError = false;
  bool _requestingWidgetPin = false;
  String? _widgetPinMessage;

  @override
  void initState() {
    super.initState();
    final thresholds = widget.settings.customThresholds;
    _pm10GoodController = _controller(thresholds.pm10GoodMax);
    _pm10NormalController = _controller(thresholds.pm10NormalMax);
    _pm10BadController = _controller(thresholds.pm10BadMax);
    _pm25GoodController = _controller(thresholds.pm25GoodMax);
    _pm25NormalController = _controller(thresholds.pm25NormalMax);
    _pm25BadController = _controller(thresholds.pm25BadMax);
  }

  @override
  void didUpdateWidget(covariant DashboardSettingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameThresholds(
      oldWidget.settings.customThresholds,
      widget.settings.customThresholds,
    )) {
      _setControllers(widget.settings.customThresholds);
    }
  }

  @override
  void dispose() {
    _pm10GoodController.dispose();
    _pm10NormalController.dispose();
    _pm10BadController.dispose();
    _pm25GoodController.dispose();
    _pm25NormalController.dispose();
    _pm25BadController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final customEnabled = widget.settings.mode == AirQualityStandardMode.custom;
    final fallbackEnabled = widget.settings.useNearbyStationFallback;

    return TerminalPanel(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              final expanding = !_expanded;
              setState(() => _expanded = expanding);
              if (expanding) {
                _revealExpandedContent(
                  revealCustomEditor:
                      widget.settings.mode == AirQualityStandardMode.custom,
                );
              }
            },
            child: SizedBox(
              height: 34,
              child: Row(
                children: [
                  const Expanded(
                    child: TerminalText(
                      'SETTINGS',
                      size: 12,
                      weight: FontWeight.w900,
                      glow: true,
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: accent,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            child: !_expanded
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      const TerminalLine(),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () {
                          final enablingCustom = !customEnabled;
                          if (!enablingCustom) {
                            setState(() {
                              _setControllers(widget.settings.customThresholds);
                              _hasValidationError = false;
                            });
                          }
                          widget.onModeChanged(
                            enablingCustom
                                ? AirQualityStandardMode.custom
                                : AirQualityStandardMode.korea,
                          );
                          if (enablingCustom) {
                            _revealExpandedContent(revealCustomEditor: true);
                          }
                        },
                        child: SizedBox(
                          height: 38,
                          child: Row(
                            children: [
                              IgnorePointer(
                                child: Checkbox(
                                  value: customEnabled,
                                  onChanged: (_) {},
                                  checkColor: terminalBlack,
                                  fillColor:
                                      WidgetStateProperty.resolveWith<Color?>(
                                        (states) =>
                                            states.contains(
                                              WidgetState.selected,
                                            )
                                            ? accent
                                            : Colors.transparent,
                                      ),
                                  side: BorderSide(
                                    color: customEnabled ? accent : dim,
                                    width: 1.4,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              const SizedBox(width: 8),
                              TerminalText(
                                '커스텀 미세먼지 기준 사용',
                                size: 11,
                                color: customEnabled ? accent : dim,
                                weight: FontWeight.w900,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (customEnabled) ...[
                        const SizedBox(height: 14),
                        _PollutantThresholdEditor(
                          key: _customEditorKey,
                          label: 'PM10',
                          controllers: [
                            _pm10GoodController,
                            _pm10NormalController,
                            _pm10BadController,
                          ],
                          baseSliderMax: 300,
                        ),
                        const SizedBox(height: 12),
                        _PollutantThresholdEditor(
                          label: 'PM2.5',
                          controllers: [
                            _pm25GoodController,
                            _pm25NormalController,
                            _pm25BadController,
                          ],
                          baseSliderMax: 150,
                        ),
                        if (_hasValidationError) ...[
                          const SizedBox(height: 8),
                          const TerminalText(
                            'ERR: GOOD < NORMAL < BAD',
                            size: 11,
                            color: terminalRed,
                            weight: FontWeight.w900,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TerminalActionButton(
                                label: 'RESET',
                                onTap: _reset,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TerminalActionButton(
                                label: 'APPLY',
                                onTap: _apply,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () => widget.onNearbyStationFallbackChanged(
                          !fallbackEnabled,
                        ),
                        child: SizedBox(
                          height: 38,
                          child: Row(
                            children: [
                              IgnorePointer(
                                child: Checkbox(
                                  value: fallbackEnabled,
                                  onChanged: (_) {},
                                  checkColor: terminalBlack,
                                  fillColor:
                                      WidgetStateProperty.resolveWith<Color?>(
                                        (states) =>
                                            states.contains(
                                              WidgetState.selected,
                                            )
                                            ? accent
                                            : Colors.transparent,
                                      ),
                                  side: BorderSide(
                                    color: fallbackEnabled ? accent : dim,
                                    width: 1.4,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalText(
                                  '측정값 없을 때 주변 측정소 사용',
                                  size: 11,
                                  color: fallbackEnabled ? accent : dim,
                                  weight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TerminalActionButton(
                              label: _requestingWidgetPin
                                  ? 'WIDGET WAIT'
                                  : '홈 화면 위젯 추가',
                              onTap: _requestHomeWidgetPin,
                              enabled: !_requestingWidgetPin,
                            ),
                          ),
                        ],
                      ),
                      if (_widgetPinMessage != null) ...[
                        const SizedBox(height: 8),
                        TerminalText(
                          _widgetPinMessage!,
                          size: 11,
                          color: dim,
                          weight: FontWeight.w800,
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  TextEditingController _controller(int value) {
    return TextEditingController(text: value.toString());
  }

  void _revealExpandedContent({bool revealCustomEditor = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (!mounted) {
        return;
      }
      final targetContext = revealCustomEditor
          ? _customEditorKey.currentContext ?? context
          : context;
      if (!targetContext.mounted) {
        return;
      }
      await Scrollable.ensureVisible(
        targetContext,
        alignment: revealCustomEditor ? 0.12 : 1,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  void _reset() {
    setState(() {
      _setControllers(AirQualityThresholds.korea);
      _hasValidationError = false;
    });
  }

  void _apply() {
    final thresholds = AirQualityThresholds(
      pm10GoodMax: _valueOf(_pm10GoodController),
      pm10NormalMax: _valueOf(_pm10NormalController),
      pm10BadMax: _valueOf(_pm10BadController),
      pm25GoodMax: _valueOf(_pm25GoodController),
      pm25NormalMax: _valueOf(_pm25NormalController),
      pm25BadMax: _valueOf(_pm25BadController),
    );

    if (!thresholds.isValid) {
      setState(() => _hasValidationError = true);
      return;
    }

    setState(() => _hasValidationError = false);
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onCustomApplied(thresholds);
  }

  Future<void> _requestHomeWidgetPin() async {
    if (_requestingWidgetPin) {
      return;
    }

    setState(() {
      _requestingWidgetPin = true;
      _widgetPinMessage = null;
    });

    final requested = await widget.onHomeWidgetPinRequested();
    if (!mounted) {
      return;
    }

    setState(() {
      _requestingWidgetPin = false;
      _widgetPinMessage = requested
          ? null
          : '이 휴대폰에서는 자동 추가가 안 됩니다. 홈 화면에서 직접 추가해 주세요.';
    });
  }

  int _valueOf(TextEditingController controller) {
    return int.tryParse(controller.text) ?? -1;
  }

  void _setControllers(AirQualityThresholds thresholds) {
    _pm10GoodController.text = thresholds.pm10GoodMax.toString();
    _pm10NormalController.text = thresholds.pm10NormalMax.toString();
    _pm10BadController.text = thresholds.pm10BadMax.toString();
    _pm25GoodController.text = thresholds.pm25GoodMax.toString();
    _pm25NormalController.text = thresholds.pm25NormalMax.toString();
    _pm25BadController.text = thresholds.pm25BadMax.toString();
  }

  bool _sameThresholds(
    AirQualityThresholds first,
    AirQualityThresholds second,
  ) {
    return first.pm10GoodMax == second.pm10GoodMax &&
        first.pm10NormalMax == second.pm10NormalMax &&
        first.pm10BadMax == second.pm10BadMax &&
        first.pm25GoodMax == second.pm25GoodMax &&
        first.pm25NormalMax == second.pm25NormalMax &&
        first.pm25BadMax == second.pm25BadMax;
  }
}

class _PollutantThresholdEditor extends StatelessWidget {
  const _PollutantThresholdEditor({
    super.key,
    required this.label,
    required this.controllers,
    required this.baseSliderMax,
  });

  final String label;
  final List<TextEditingController> controllers;
  final int baseSliderMax;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalText(label, size: 13, weight: FontWeight.w900, glow: true),
        const SizedBox(height: 4),
        for (var index = 0; index < controllers.length; index++) ...[
          _ThresholdSliderRow(
            label: const ['GOOD', 'NORMAL', 'BAD'][index],
            controllers: controllers,
            index: index,
            baseSliderMax: baseSliderMax,
          ),
          if (index != controllers.length - 1) const SizedBox(height: 2),
        ],
      ],
    );
  }
}

class _ThresholdSliderRow extends StatelessWidget {
  const _ThresholdSliderRow({
    required this.label,
    required this.controllers,
    required this.index,
    required this.baseSliderMax,
  });

  final String label;
  final List<TextEditingController> controllers;
  final int index;
  final int baseSliderMax;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final dim = dimForTerminalColor(accent);
    final faint = faintForTerminalColor(accent);

    return ListenableBuilder(
      listenable: Listenable.merge(controllers),
      builder: (context, _) {
        final values = [
          for (final controller in controllers) _value(controller),
        ];
        final minimum = switch (index) {
          0 => 0,
          1 => values[0] + 1,
          _ => values[1] + 1,
        };
        final dynamicMaximum = math.max(
          baseSliderMax,
          ((values[index] + 49) ~/ 50) * 50,
        );
        final maximum = switch (index) {
          0 => math.max(minimum, values[1] - 1),
          1 => math.max(minimum, values[2] - 1),
          _ => math.max(minimum, dynamicMaximum),
        };
        final sliderValue = values[index].clamp(minimum, maximum).toDouble();

        return SizedBox(
          height: 36,
          child: Row(
            children: [
              SizedBox(
                width: 54,
                child: TerminalText(
                  label,
                  size: 11,
                  color: dim,
                  weight: FontWeight.w900,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2,
                    activeTrackColor: accent,
                    inactiveTrackColor: faint,
                    thumbColor: accent,
                    overlayColor: accent.withValues(alpha: 0.12),
                    tickMarkShape: SliderTickMarkShape.noTickMark,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 13,
                    ),
                  ),
                  child: Slider(
                    value: sliderValue,
                    min: minimum.toDouble(),
                    max: maximum.toDouble(),
                    divisions: math.max(1, maximum - minimum),
                    onChanged: (value) {
                      controllers[index].text = value.round().toString();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 42,
                height: 28,
                child: TextField(
                  controller: controllers[index],
                  keyboardType: TextInputType.number,
                  textInputAction: index == controllers.length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                  ),
                  cursorColor: accent,
                  decoration: InputDecoration(
                    counterText: '',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 5,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: faint),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: accent, width: 1.4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  int _value(TextEditingController controller) {
    return int.tryParse(controller.text) ?? 0;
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
