import 'dart:async';

import 'package:flutter/material.dart';

/// Latar gradasi ambient dengan motif titik & kilau samar khas buku jurnal.
/// Dibungkus RepaintBoundary supaya scroll grid dan animasi tetap ringan.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
                    colors: isDark
                        ? const [
                            Color(0xFF0A1929),
                            Color(0xFF0F243A),
                            Color(0xFF14304C),
                          ]
                        : const [
                            Color(0xFFF6F2EA),
                            Color(0xFFF1F1EC),
                            Color(0xFFE7EFF3),
                          ],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Bias cahaya biru laut lembut di sudut kanan atas.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.95, -0.88),
                          radius: 0.95,
                          colors: isDark
                              ? [
                                  const Color(0xFF2B6D94)
                                      .withValues(alpha: 0.25),
                                  Colors.transparent,
                                ]
                              : [
                                  const Color(0xFFC8E0E9)
                                      .withValues(alpha: 0.45),
                                  Colors.transparent,
                                ],
                        ),
                      ),
                    ),
                    // Bias cahaya hangat lembut di sudut kiri bawah.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.95, 0.92),
                          radius: 0.85,
                          colors: isDark
                              ? [
                                  const Color(0xFF1B4D70)
                                      .withValues(alpha: 0.24),
                                  Colors.transparent,
                                ]
                              : [
                                  const Color(0xFFF0DFCE)
                                      .withValues(alpha: 0.40),
                                  Colors.transparent,
                                ],
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _JournalPatternPainter(isDark: isDark),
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
  const _JournalPatternPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    const double spacing = 28;
    final dotPaint = Paint()
      ..color = isDark
          ? const Color(0xFF8CC8EC).withValues(alpha: 0.07)
          : const Color(0xFF275E73).withValues(alpha: 0.065)
      ..style = PaintingStyle.fill;

    final sparkPaint = Paint()
      ..color = isDark
          ? const Color(0xFFA8D8F2).withValues(alpha: 0.09)
          : const Color(0xFF275E73).withValues(alpha: 0.075)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    var row = 0;
    for (double y = 14; y < size.height; y += spacing) {
      var col = 0;
      for (double x = 14; x < size.width; x += spacing) {
        final offsetX = row.isOdd ? spacing / 2 : 0.0;
        final dx = x + offsetX;
        if (dx > size.width) continue;

        final isSparkle = (row * 7 + col * 11) % 23 == 0;
        if (isSparkle) {
          const arm = 3.6;
          canvas.drawLine(Offset(dx - arm, y), Offset(dx + arm, y), sparkPaint);
          canvas.drawLine(Offset(dx, y - arm), Offset(dx, y + arm), sparkPaint);
        } else {
          canvas.drawCircle(Offset(dx, y), 1.15, dotPaint);
        }
        col++;
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant _JournalPatternPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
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
