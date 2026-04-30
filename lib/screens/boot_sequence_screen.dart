import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/terminal_theme.dart';
import '../widgets/crt_widgets.dart';
import 'dust_dashboard_screen.dart';

class BootSequenceScreen extends StatefulWidget {
  const BootSequenceScreen({super.key});

  @override
  State<BootSequenceScreen> createState() => _BootSequenceScreenState();
}

class _BootSequenceScreenState extends State<BootSequenceScreen> {
  static const _bootCommand =
      '> boot /dev/dust-sensor --kor --no-ads --fast-read';

  String _typedCommand = '';
  bool _showSensorLog = false;
  bool _showKernelLog = false;
  bool _bootComplete = false;

  @override
  void initState() {
    super.initState();
    unawaited(_runBootSequence());
  }

  Future<void> _runBootSequence() async {
    await Future<void>.delayed(const Duration(milliseconds: 280));
    for (var i = 0; i <= _bootCommand.length; i++) {
      if (!mounted) {
        return;
      }
      setState(() => _typedCommand = _bootCommand.substring(0, i));
      await Future<void>.delayed(const Duration(milliseconds: 24));
    }

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) {
      return;
    }
    setState(() => _showSensorLog = true);

    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) {
      return;
    }
    setState(() => _showKernelLog = true);

    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (!mounted) {
      return;
    }
    setState(() => _bootComplete = true);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 520),
      reverseDuration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _bootComplete
          ? const DustDashboardScreen(key: ValueKey('dashboard'))
          : _BootTerminalFrame(
              key: const ValueKey('boot'),
              typedCommand: _typedCommand,
              showSensorLog: _showSensorLog,
              showKernelLog: _showKernelLog,
              cursor: _cursor,
            ),
      transitionBuilder: (child, animation) {
        return CrtBootTransition(animation: animation, child: child);
      },
    );
  }
}

class _BootTerminalFrame extends StatelessWidget {
  const _BootTerminalFrame({
    super.key,
    required this.typedCommand,
    required this.showSensorLog,
    required this.showKernelLog,
    required this.cursor,
  });

  final String typedCommand;
  final bool showSensorLog;
  final bool showKernelLog;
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
                        const TerminalText(
                          '[ OK ] sensor bus mounted',
                          size: 12,
                          color: terminalDim,
                        ),
                      if (showKernelLog)
                        const TerminalText(
                          '[ OK ] no advertisement daemon found',
                          size: 12,
                          color: terminalDim,
                        ),
                      const Spacer(),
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

extension on _BootSequenceScreenState {
  String get _cursor {
    final blinkOn = DateTime.now().millisecondsSinceEpoch ~/ 250 % 2 == 0;
    return blinkOn ? '_' : ' ';
  }
}
