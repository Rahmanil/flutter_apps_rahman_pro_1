import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Lightweight confetti burst driven by an [Animation] from 0 to 1.
class ConfettiOverlay extends StatelessWidget {
  const ConfettiOverlay({super.key, required this.animation, this.count = 70});

  final Animation<double> animation;
  final int count;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        if (t == 0 || t == 1) return const SizedBox.expand();
        return CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(t, count),
        );
      },
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.count);
  final double t;
  final int count;

  static const _colors = [
    Color(0xFFE8B84A),
    Color(0xFF2F9E6E),
    Color(0xFFE0527A),
    Color(0xFF3BA8C8),
    Color(0xFFF2D27A),
    Color(0xFFB98835),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final fade = t < 0.75 ? 1.0 : (1 - t) / 0.25;
    for (var i = 0; i < count; i++) {
      final fromLeft = i.isEven;
      // Launch up and inward from either side, then fall under gravity.
      final angle = 0.25 + rnd.nextDouble() * 0.9;
      final speed = 0.55 + rnd.nextDouble() * 0.7;
      final originX = fromLeft ? 0.0 : size.width;
      final originY = size.height * (0.45 + rnd.nextDouble() * 0.1);
      final vx = math.sin(angle) * speed * size.width * (fromLeft ? 1 : -1);
      final vy = -math.cos(angle) * speed * size.height * 0.9;
      final g = size.height * 1.4;
      final x = originX + vx * t;
      final y = originY + vy * t + 0.5 * g * t * t;
      final paint = Paint()..color = _colors[i % _colors.length].withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 10 * (rnd.nextDouble() - 0.5) * 4);
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 3.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -2.5, 10, 5), const Radius.circular(1.5)),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
