import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Horizontal animated liquid progress bar transitioning smoothly through
/// Red -> Yellow -> Light Green -> Green.
class LiquidProgressBar extends StatefulWidget {
  const LiquidProgressBar({
    super.key,
    required this.progress,
    this.height = 18,
    this.borderRadius = 999,
    this.showPercentageLabel = false,
  });

  final double progress;
  final double height;
  final double borderRadius;
  final bool showPercentageLabel;

  @override
  State<LiquidProgressBar> createState() => _LiquidProgressBarState();
}

class _LiquidProgressBarState extends State<LiquidProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _syncWaveAnimation();
  }

  @override
  void didUpdateWidget(covariant LiquidProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncWaveAnimation();
  }

  void _syncWaveAnimation() {
    final p = widget.progress.clamp(0.0, 1.0);
    // Only animate the liquid wave while partially filled so idle 0% or 100%
    // bars consume zero background ticker frames.
    if (p > 0.0 && p < 1.0) {
      if (!_waveController.isAnimating) {
        _waveController.repeat();
      }
    } else {
      if (_waveController.isAnimating) {
        _waveController.stop();
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clamped = widget.progress.clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final borderColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, animatedProgress, _) {
        final pct = (animatedProgress * 100).round();
        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: borderColor, width: 0.8),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _HorizontalLiquidPainter(
                        progress: animatedProgress,
                        phase: _waveController.value * 2 * math.pi,
                      ),
                    );
                  },
                ),
                if (widget.showPercentageLabel)
                  Center(
                    child: Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: animatedProgress > 0.52
                            ? Colors.white
                            : (isDark ? Colors.white : const Color(0xFF0F172A)),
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

class _HorizontalLiquidPainter extends CustomPainter {
  _HorizontalLiquidPainter({
    required this.progress,
    required this.phase,
  });

  final double progress;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001 || size.width <= 0 || size.height <= 0) return;

    final fillWidth = (size.width * progress).clamp(0.0, size.width);
    final colors = LiquidProgressPalette.liquidGradientForProgress(progress);

    final rect = Rect.fromLTWH(0, 0, fillWidth, size.height);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: colors,
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(rect);

    if (progress >= 0.995) {
      canvas.drawRect(Offset.zero & size, paint);
      _drawTopGloss(canvas, size.width, size.height);
      return;
    }

    // Draw liquid body with a smooth vertical sinusoidal wave front on the right edge
    final waveAmp = math.min(4.5, size.height * 0.22);
    final path = Path()..moveTo(0, 0);

    final topX = (fillWidth + math.sin(phase) * waveAmp).clamp(0.0, size.width);
    path.lineTo(topX, 0);

    const steps = 10;
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      final y = size.height * t;
      final x = (fillWidth + math.sin(phase + t * math.pi * 2.2) * waveAmp)
          .clamp(0.0, size.width);
      path.lineTo(x, y);
    }

    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);

    // Subtle secondary translucent wave behind the front edge for depth
    final backPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18);
    final backPath = Path()..moveTo(0, 0);
    final backBase = (fillWidth - 2.0).clamp(0.0, size.width);
    backPath.lineTo(
      (backBase + math.cos(phase + 1.1) * waveAmp * 0.9).clamp(0.0, size.width),
      0,
    );
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      final y = size.height * t;
      final x = (backBase + math.cos(phase + 1.1 + t * math.pi * 2.0) * waveAmp)
          .clamp(0.0, size.width);
      backPath.lineTo(x, y);
    }
    backPath.lineTo(0, size.height);
    backPath.close();
    canvas.drawPath(backPath, backPaint);

    _drawTopGloss(canvas, fillWidth, size.height);
  }

  void _drawTopGloss(Canvas canvas, double width, double height) {
    final glossRect = Rect.fromLTWH(0, 1, width, height * 0.34);
    final glossPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.20);
    canvas.drawRect(glossRect, glossPaint);
  }

  @override
  bool shouldRepaint(covariant _HorizontalLiquidPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.phase != phase;
  }
}
