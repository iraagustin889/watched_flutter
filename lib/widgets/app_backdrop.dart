import 'dart:async';

import 'package:flutter/material.dart';

/// Latar gradasi ambient dengan motif titik & kilau khas buku jurnal
/// yang otomatis mengikuti palet warna aktif.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final baseBg = theme.scaffoldBackgroundColor;

    final topLeftBg = Color.alphaBlend(
      colorScheme.primary.withValues(alpha: isDark ? 0.15 : 0.05),
      baseBg,
    );
    final bottomRightBg = Color.alphaBlend(
      colorScheme.secondary.withValues(alpha: isDark ? 0.11 : 0.06),
      baseBg,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [topLeftBg, baseBg, bottomRightBg],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [

                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.95, -0.88),
                          radius: 0.95,
                          colors: [
                            colorScheme.primary
                                .withValues(alpha: isDark ? 0.36 : 0.16),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.95, 0.92),
                          radius: 0.85,
                          colors: [
                            colorScheme.secondary
                                .withValues(alpha: isDark ? 0.26 : 0.16),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _JournalPatternPainter(
                        isDark: isDark,
                        primaryColor: colorScheme.primary,
                        secondaryColor: colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _JournalPatternPainter extends CustomPainter {
  const _JournalPatternPainter({
    required this.isDark,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final bool isDark;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    const double spacing = 28;
    final dotPaint = Paint()
      ..color = primaryColor.withValues(alpha: isDark ? 0.22 : 0.22)
      ..style = PaintingStyle.fill;

    final sparkPaint = Paint()
      ..color = secondaryColor.withValues(alpha: isDark ? 0.42 : 0.36)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const double dotRadius = 1.5;
    const double arm = 4.6;

    var row = 0;
    for (double y = 14; y < size.height; y += spacing) {
      var col = 0;
      for (double x = 14; x < size.width; x += spacing) {
        final offsetX = row.isOdd ? spacing / 2 : 0.0;
        final dx = x + offsetX;
        if (dx > size.width) continue;

        final isSparkle = (row * 7 + col * 11) % 23 == 0;
        if (isSparkle) 
        {
          canvas.drawLine(Offset(dx - arm, y), Offset(dx + arm, y), sparkPaint);
          canvas.drawLine(Offset(dx, y - arm), Offset(dx, y + arm), sparkPaint);
        } else {
          canvas.drawCircle(Offset(dx, y), dotRadius, dotPaint);
        }
        col++;
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant _JournalPatternPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

/// Efek membal tipis saat kartu ditekan jari tanpa mengganggu InkWell atau scroll.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.scaleFactor = 0.968,
  });

  final Widget child;
  final double scaleFactor;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scaleFactor : 1.0,
        duration: Duration(milliseconds: _pressed ? 95 : 155),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Animasi masuk bertahap untuk kartu pertama agar layar terasa hidup
/// tanpa memperlambat scroll pada daftar panjang.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance> {
  Timer? _timer;
  late bool _visible;

  bool get _shouldAnimate => widget.index < 8;

  @override
  void initState() {
    super.initState();
    if (!_shouldAnimate) {
      _visible = true;
      return;
    }

    _visible = false;
    final delayMs = widget.index * 35;
    _timer = Timer(Duration(milliseconds: delayMs), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldAnimate) return widget.child;

    return AnimatedOpacity(
      opacity: _visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.045),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
