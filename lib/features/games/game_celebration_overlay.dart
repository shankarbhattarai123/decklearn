import 'dart:math';

import 'package:flutter/material.dart';

/// Pure-Flutter animated confetti burst overlay for game & milestone celebrations.
class ConfettiBurstOverlay extends StatefulWidget {
  const ConfettiBurstOverlay({
    super.key,
    required this.child,
    required this.triggerCount,
  });

  final Widget child;
  final int triggerCount;

  @override
  State<ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<ConfettiBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  List<_Particle> _particles = const [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.triggerCount > 0) {
      _fire();
    }
  }

  @override
  void didUpdateWidget(covariant ConfettiBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerCount > oldWidget.triggerCount) {
      _fire();
    }
  }

  void _fire() {
    final rng = Random(widget.triggerCount * 31 + 7);
    const palette = [
      Color(0xFF7A63C9),
      Color(0xFF2B6A4D),
      Color(0xFFE6A520),
      Color(0xFFE0523C),
      Color(0xFF3E6BB8),
      Color(0xFFE91E63),
    ];
    _particles = List.generate(36, (i) {
      final angle = -pi / 2 + (rng.nextDouble() - 0.5) * pi * 0.9;
      final speed = 140 + rng.nextDouble() * 240;
      return _Particle(
        dx: cos(angle) * speed,
        dy: sin(angle) * speed,
        color: palette[i % palette.length],
        size: 5 + rng.nextDouble() * 5,
        rotationSpeed: (rng.nextDouble() - 0.5) * 10,
      );
    });
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_particles.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  if (_controller.value == 0 || _controller.value == 1) {
                    return const SizedBox.shrink();
                  }
                  return CustomPaint(
                    painter: _ConfettiPainter(
                      particles: _particles,
                      progress: _controller.value,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _Particle {
  const _Particle({
    required this.dx,
    required this.dy,
    required this.color,
    required this.size,
    required this.rotationSpeed,
  });

  final double dx;
  final double dy;
  final Color color;
  final double size;
  final double rotationSpeed;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  final List<_Particle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.35);
    const gravity = 460.0;
    final opacity = (1.0 - progress).clamp(0.0, 1.0);

    for (final p in particles) {
      final t = progress;
      final x = origin.dx + p.dx * t;
      final y = origin.dy + p.dy * t + 0.5 * gravity * t * t;
      final paint = Paint()..color = p.color.withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotationSpeed * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Reusable end-of-game summary view with score, combo, XP earned, and actions.
class GameSummaryView extends StatelessWidget {
  const GameSummaryView({
    super.key,
    required this.title,
    required this.scoreLabel,
    required this.subtitle,
    required this.xpEarned,
    this.bestCombo,
    required this.onPlayAgain,
    required this.onDone,
  });

  final String title;
  final String scoreLabel;
  final String subtitle;
  final int xpEarned;
  final int? bestCombo;
  final VoidCallback onPlayAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  size: 64,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(title, style: textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  scoreLabel,
                  style: textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.bolt_rounded, size: 18),
                      label: Text('+$xpEarned XP'),
                    ),
                    if (bestCombo != null && bestCombo! > 1)
                      Chip(
                        avatar: const Icon(
                          Icons.local_fire_department_rounded,
                          size: 18,
                        ),
                        label: Text('${bestCombo}x Best Combo'),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onDone,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Done'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onPlayAgain,
                        icon: const Icon(Icons.replay),
                        label: const Text('Play Again'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
