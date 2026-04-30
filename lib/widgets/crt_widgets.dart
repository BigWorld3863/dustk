import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/terminal_theme.dart';

class TerminalPanel extends StatelessWidget {
  const TerminalPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.emphasis = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final faint = faintForTerminalColor(accent);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: terminalBlack.withValues(alpha: emphasis ? 0.84 : 0.66),
        border: Border.all(
          color: emphasis ? accent : faint,
          width: emphasis ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: emphasis ? 0.2 : 0.1),
            blurRadius: emphasis ? 18 : 10,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.72),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class TerminalText extends StatelessWidget {
  const TerminalText(
    this.text, {
    super.key,
    this.size = 14,
    this.color,
    this.weight = FontWeight.w600,
    this.height = 1.2,
    this.glow = false,
  });

  final String text;
  final double size;
  final Color? color;
  final FontWeight weight;
  final double height;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.primary;

    return Text(
      text,
      softWrap: true,
      style: TextStyle(
        color: resolvedColor,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
        fontFamily: 'monospace',
        fontFamilyFallback: const ['Consolas', 'Courier New', 'Roboto Mono'],
        shadows: glow
            ? [
                Shadow(
                  color: resolvedColor.withValues(alpha: 0.75),
                  blurRadius: 9,
                ),
              ]
            : null,
      ),
    );
  }
}

class TerminalLine extends StatelessWidget {
  const TerminalLine({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(height: 1, color: faintForTerminalColor(accent));
  }
}

class CrtGlass extends StatelessWidget {
  const CrtGlass({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF061106),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: faintForTerminalColor(accent), width: 7),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.22),
              blurRadius: 26,
              spreadRadius: -4,
            ),
            const BoxShadow(
              color: Colors.black,
              blurRadius: 32,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class CrtBackdrop extends StatelessWidget {
  const CrtBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return CustomPaint(
      painter: CrtBackdropPainter(accent: accent),
      child: const SizedBox.expand(),
    );
  }
}

class CrtBackdropPainter extends CustomPainter {
  CrtBackdropPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = Colors.black);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(terminalBlack, accent, 0.2)!,
          Color.lerp(terminalBlack, accent, 0.1)!,
          const Color(0xFF071007),
        ],
        stops: const [0, 0.72, 1],
      ).createShader(rect);
    canvas.drawRect(rect, glow);

    final casePaint = Paint()..color = const Color(0xFF171713);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(4), const Radius.circular(28)),
      casePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CrtBackdropPainter oldDelegate) {
    return oldDelegate.accent != accent;
  }
}

class CrtOverlay extends StatelessWidget {
  const CrtOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return IgnorePointer(
      child: CustomPaint(
        painter: CrtOverlayPainter(accent: accent),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class CrtOverlayPainter extends CustomPainter {
  CrtOverlayPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final scanline = Paint()
      ..color = accent.withValues(alpha: 0.045)
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scanline);
    }

    final thickLine = Paint()
      ..color = Colors.black.withValues(alpha: 0.12)
      ..strokeWidth = 2;
    for (var y = 2.0; y < size.height; y += 12) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), thickLine);
    }

    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.transparent,
          Colors.transparent,
          Colors.black.withValues(alpha: 0.18),
        ],
        stops: const [0.62, 0.88, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);

    final glare = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.06),
          Colors.transparent,
          Colors.transparent,
        ],
        stops: const [0, 0.28, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glare);
  }

  @override
  bool shouldRepaint(covariant CrtOverlayPainter oldDelegate) {
    return oldDelegate.accent != accent;
  }
}

class CrtBootTransition extends StatelessWidget {
  const CrtBootTransition({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) {
        final value = curved.value;
        final scan = math.sin(value * math.pi).clamp(0.0, 1.0);

        return Opacity(
          opacity: value,
          child: Transform.scale(
            scaleX: 0.992 + (0.008 * value),
            scaleY: 0.965 + (0.035 * value),
            child: Stack(
              children: [
                child!,
                if (scan > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: BootFlashPainter(intensity: scan),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class BootFlashPainter extends CustomPainter {
  BootFlashPainter({required this.intensity});

  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final lineY = size.height * (0.18 + (0.64 * intensity));
    final flashPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          terminalGreen.withValues(alpha: 0.18 * intensity),
          Colors.white.withValues(alpha: 0.08 * intensity),
          terminalGreen.withValues(alpha: 0.14 * intensity),
          Colors.transparent,
        ],
        stops: const [0, 0.43, 0.5, 0.57, 1],
      ).createShader(Rect.fromLTWH(0, lineY - 58, size.width, 116));

    canvas.drawRect(Rect.fromLTWH(0, lineY - 58, size.width, 116), flashPaint);

    final collapsePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.08 * intensity);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.04 * intensity),
      collapsePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        size.height * (1 - (0.04 * intensity)),
        size.width,
        size.height * 0.04 * intensity,
      ),
      collapsePaint,
    );
  }

  @override
  bool shouldRepaint(covariant BootFlashPainter oldDelegate) {
    return oldDelegate.intensity != intensity;
  }
}
