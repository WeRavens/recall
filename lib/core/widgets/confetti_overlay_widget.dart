import 'dart:math' as math;
import 'package:flutter/material.dart';

class ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double rotation;
  double vRotation;
  double opacity;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.vRotation,
    required this.opacity,
  });
}

class ConfettiOverlayWidget extends StatefulWidget {
  final Widget child;

  const ConfettiOverlayWidget({super.key, required this.child});

  @override
  State<ConfettiOverlayWidget> createState() => _ConfettiOverlayWidgetState();
}

class _ConfettiOverlayWidgetState extends State<ConfettiOverlayWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final List<ConfettiParticle> _particles = [];
  final math.Random _random = math.Random();

  final List<Color> _colors = const [
    Color(0xFF00E599), // Neon Emerald
    Color(0xFF00D2FF), // Cyan
    Color(0xFFFFD600), // Gold/Star
    Color(0xFFFF5277), // Pink/Red
    Color(0xFFB388FF), // Purple
    Color(0xFFFFFFFF), // White spark
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    _initParticles();
    _ctrl.addListener(() {
      _updateParticles();
    });
    _ctrl.forward();
  }

  void _initParticles() {
    _particles.clear();
    for (int i = 0; i < 65; i++) {
      final angle = _random.nextDouble() * math.pi * 2;
      final speed = 3.0 + _random.nextDouble() * 7.0;
      _particles.add(
        ConfettiParticle(
          x: 0.5,
          y: 0.35,
          vx: math.cos(angle) * speed * 0.0035,
          vy: math.sin(angle) * speed * 0.0035 - 0.005,
          size: 5.0 + _random.nextDouble() * 6.0,
          color: _colors[_random.nextInt(_colors.length)],
          rotation: _random.nextDouble() * math.pi * 2,
          vRotation: (_random.nextDouble() - 0.5) * 0.25,
          opacity: 1.0,
        ),
      );
    }
  }

  void _updateParticles() {
    for (final p in _particles) {
      p.x += p.vx;
      p.y += p.vy;
      p.vy += 0.00018; // gravity
      p.rotation += p.vRotation;
      p.opacity = (1.0 - _ctrl.value * 0.95).clamp(0.0, 1.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              return CustomPaint(
                size: Size.infinite,
                painter: _ConfettiPainter(particles: _particles),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;

  _ConfettiPainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      if (p.opacity <= 0.01) continue;
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      final px = p.x * size.width;
      final py = p.y * size.height;
      canvas.translate(px, py);
      canvas.rotate(p.rotation);

      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: p.size,
        height: p.size * 0.65,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}
