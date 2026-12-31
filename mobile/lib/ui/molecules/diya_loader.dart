import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/vraj_theme.dart';

const List<String> _kReflectionPhrases = [
  'Reflecting on your question...',
  'Searching the Bhagavad Gita...',
  'Finding verses that speak to you...',
  'Composing calm guidance...',
];

/// Full loading placeholder for AdviceScreen featuring the animated Diya Flame,
/// rotating reflection messages, and a subtle shimmering verse card skeleton.
class DiyaLoadingView extends StatefulWidget {
  const DiyaLoadingView({super.key});

  @override
  State<DiyaLoadingView> createState() => _DiyaLoadingViewState();
}

class _DiyaLoadingViewState extends State<DiyaLoadingView> with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;
  Timer? _phraseTimer;
  int _phraseIndex = 0;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _phraseTimer = Timer.periodic(const Duration(milliseconds: 2400), (_) {
      if (!mounted) return;
      setState(() => _phraseIndex = (_phraseIndex + 1) % _kReflectionPhrases.length);
    });
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Column(
              children: [
                const DiyaFlameLoader(size: 112),
                const SizedBox(height: 14),
                SizedBox(
                  height: 24,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.18),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Text(
                      _kReflectionPhrases[_phraseIndex],
                      key: ValueKey(_phraseIndex),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: VrajColors.peacock,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Grounding in the Bhagavad Gita',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: VrajColors.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: _shimmerController,
          builder: (_, __) => _VerseSkeletonCard(progress: _shimmerController.value),
        ),
      ],
    );
  }
}

/// Pure Flutter CustomPainter rendering a calm flickering Diya Flame with
/// pulsing golden aura and rising embers.
class DiyaFlameLoader extends StatefulWidget {
  const DiyaFlameLoader({super.key, this.size = 104});

  final double size;

  @override
  State<DiyaFlameLoader> createState() => _DiyaFlameLoaderState();
}

class _DiyaFlameLoaderState extends State<DiyaFlameLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, __) => CustomPaint(
            painter: _DiyaPainter(t: _controller.value),
          ),
        ),
      ),
    );
  }
}

class _DiyaPainter extends CustomPainter {
  const _DiyaPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);

    final angle = t * math.pi * 2;

    // 1. Pulsing radial golden glow behind the flame.
    final glowScale = 0.92 + 0.14 * (0.5 + 0.5 * math.sin(angle));
    final glowRadius = 33.0 * glowScale;
    final glowCenter = const Offset(50, 43);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          VrajColors.goldSoft.withValues(alpha: 0.95),
          VrajColors.gold.withValues(alpha: 0.30 + 0.15 * math.sin(angle)),
          VrajColors.gold.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius));
    canvas.drawCircle(glowCenter, glowRadius, glowPaint);

    // 2. Three rising golden embers.
    _drawEmber(canvas, baseX: 44, baseY: 36, radius: 1.8, phase: t);
    _drawEmber(canvas, baseX: 55, baseY: 32, radius: 1.4, phase: (t + 0.37) % 1.0);
    _drawEmber(canvas, baseX: 50, baseY: 29, radius: 1.6, phase: (t + 0.68) % 1.0);

    // 3. Gently flickering outer flame + bright cream inner core.
    final swayRad = math.sin(angle * 2) * 0.032 + math.sin(angle * 3) * 0.015;
    final stretchY = 1.0 + 0.065 * math.sin(angle * 2 + 0.5);
    final scaleX = 1.0 - 0.04 * math.sin(angle * 2 + 0.5);

    canvas.save();
    canvas.translate(50, 58);
    canvas.rotate(swayRad);
    canvas.scale(scaleX, stretchY);
    canvas.translate(-50, -58);

    final outerFlame = Path()
      ..moveTo(50, 21)
      ..cubicTo(60, 35, 62, 48, 50, 58)
      ..cubicTo(38, 48, 40, 35, 50, 21)
      ..close();
    canvas.drawPath(outerFlame, Paint()..color = VrajColors.gold);

    final innerFlame = Path()
      ..moveTo(50, 32)
      ..cubicTo(56, 41, 56, 50, 50, 56)
      ..cubicTo(44, 50, 44, 41, 50, 32)
      ..close();
    canvas.drawPath(innerFlame, Paint()..color = VrajColors.goldSoft);
    canvas.restore();

    // 4. Peacock-teal diya bowl with warm gold rim.
    final bowlPath = Path()
      ..moveTo(24, 60)
      ..quadraticBezierTo(50, 76, 76, 60)
      ..quadraticBezierTo(72, 78, 50, 80)
      ..quadraticBezierTo(28, 78, 24, 60)
      ..close();
    canvas.drawPath(bowlPath, Paint()..color = VrajColors.peacock);
    canvas.drawPath(
      bowlPath,
      Paint()
        ..color = VrajColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final rimRect = Rect.fromCenter(center: const Offset(50, 60), width: 52, height: 10);
    canvas.drawOval(rimRect, Paint()..color = const Color(0xFF15677A));
    canvas.drawOval(
      rimRect,
      Paint()
        ..color = VrajColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    canvas.restore();
  }

  void _drawEmber(
    Canvas canvas, {
    required double baseX,
    required double baseY,
    required double radius,
    required double phase,
  }) {
    final eased = 1.0 - math.pow(1.0 - phase, 2).toDouble();
    final y = baseY - eased * 26.0;
    final x = baseX + math.sin(phase * math.pi * 2) * 2.2;
    final opacity = (1.0 - phase).clamp(0.0, 1.0) * 0.88;
    final r = radius * (1.0 - phase * 0.72);
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()..color = VrajColors.gold.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _DiyaPainter oldDelegate) => oldDelegate.t != t;
}

class _VerseSkeletonCard extends StatelessWidget {
  const _VerseSkeletonCard({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final beginX = -1.6 + progress * 3.2;
    final gradient = LinearGradient(
      begin: Alignment(beginX - 0.6, 0),
      end: Alignment(beginX + 0.6, 0),
      colors: const [
        VrajColors.surfaceAlt,
        Color(0xFFFBF5E9),
        VrajColors.surfaceAlt,
      ],
    );

    Widget bar({double? width, double height = 12}) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                bar(width: 68, height: 18),
                bar(width: 58, height: 18),
              ],
            ),
            const SizedBox(height: 14),
            bar(width: double.infinity),
            const SizedBox(height: 8),
            bar(width: 230),
            const SizedBox(height: 12),
            bar(width: double.infinity, height: 10),
            const SizedBox(height: 6),
            bar(width: 190, height: 10),
          ],
        ),
      ),
    );
  }
}
