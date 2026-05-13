import 'dart:math';
import 'package:flutter/material.dart';

class ProcessingAnimation extends StatefulWidget {
  final double size;

  const ProcessingAnimation({super.key, this.size = 120});

  @override
  State<ProcessingAnimation> createState() => _ProcessingAnimationState();
}

class _ProcessingAnimationState extends State<ProcessingAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _ProcessingPainter(
            animationValue: _controller.value,
            color1: const Color(0xFF6C63FF),
            color2: const Color(0xFF00D9FF),
          ),
        );
      },
    );
  }
}

class _ProcessingPainter extends CustomPainter {
  final double animationValue;
  final Color color1;
  final Color color2;

  _ProcessingPainter({
    required this.animationValue,
    required this.color1,
    required this.color2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.35;

    // Pulsing glow background
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(color1, color2, (sin(animationValue * 2 * pi) + 1) / 2)!
              .withAlpha(60),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.6));

    final pulseScale = 1.0 + sin(animationValue * 2 * pi) * 0.08;
    canvas.drawCircle(center, radius * 1.6 * pulseScale, glowPaint);

    // Main circle
    final mainPaint = Paint()
      ..shader = LinearGradient(
        colors: [color1, color2],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius * 0.6, mainPaint);

    // Inner icon area
    final iconPaint = Paint()..color = Colors.white;
    canvas.drawCircle(center, radius * 0.22, iconPaint);

    // Orbiting dots
    final orbitRadius = radius * 0.9;
    for (int i = 0; i < 3; i++) {
      final angle = (animationValue * 2 * pi) + (i * 2 * pi / 3);
      final dx = center.dx + orbitRadius * cos(angle);
      final dy = center.dy + orbitRadius * sin(angle);
      final dotColor = Color.lerp(color1, color2, i / 2)!;
      final dotPaint = Paint()..color = dotColor;
      canvas.drawCircle(Offset(dx, dy), radius * 0.1, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ProcessingPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
