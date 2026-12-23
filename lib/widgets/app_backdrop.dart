import 'dart:async';

import 'package:flutter/material.dart';

/// Latar polos yang mengikuti palet warna aktif.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SizedBox.expand(child: child),
    );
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
