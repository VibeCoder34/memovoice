import 'dart:math';
import 'package:flutter/material.dart';

class WaveformWidget extends StatefulWidget {
  final Stream<double> amplitudeStream;
  final int barCount;
  final Color color;
  final double height;

  const WaveformWidget({
    super.key,
    required this.amplitudeStream,
    this.barCount = 7,
    this.color = Colors.white,
    this.height = 60,
  });

  @override
  State<WaveformWidget> createState() => _WaveformWidgetState();
}

class _WaveformWidgetState extends State<WaveformWidget> {
  final List<double> _bars = [];
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    _bars.addAll(List.generate(widget.barCount, (_) => 0.1));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double>(
      stream: widget.amplitudeStream,
      builder: (context, snapshot) {
        final amp = snapshot.data ?? 0.0;

        // Shift bars left and add new value with slight randomness
        if (_bars.length >= widget.barCount) {
          _bars.removeAt(0);
        }
        _bars.add((amp + _rng.nextDouble() * 0.1).clamp(0.05, 1.0));

        return SizedBox(
          height: widget.height,
          child: CustomPaint(
            painter: _WaveformPainter(bars: List.from(_bars), color: widget.color),
            size: Size.infinite,
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> bars;
  final Color color;

  _WaveformPainter({required this.bars, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withAlpha(200)
      ..style = PaintingStyle.fill
      ..strokeCap = StrokeCap.round;

    if (bars.isEmpty) return;

    final barWidth = (size.width / bars.length) * 0.6;
    final gap = size.width / bars.length;

    for (int i = 0; i < bars.length; i++) {
      final barHeight = size.height * bars[i].clamp(0.05, 1.0);
      final x = gap * i + gap / 2 - barWidth / 2;
      final y = (size.height - barHeight) / 2;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => old.bars != bars;
}

/// Static idle waveform with sine-wave appearance (used when not recording).
class IdleWaveformWidget extends StatelessWidget {
  final Color color;
  final double height;

  const IdleWaveformWidget({
    super.key,
    this.color = Colors.white,
    this.height = 60,
  });

  @override
  Widget build(BuildContext context) {
    final bars = [0.2, 0.4, 0.6, 0.9, 0.6, 0.4, 0.2];
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _WaveformPainter(bars: bars, color: color.withAlpha(100)),
        size: Size.infinite,
      ),
    );
  }
}
