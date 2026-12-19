import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'exercise.dart';
import 'get_ready_screen.dart';

// draws a dashed rounded border
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 11; // 6 drawn + 5 gap
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

class TrainTab extends StatelessWidget {
  const TrainTab({super.key});

  Widget _tile(BuildContext context, int i) {
    final e = exercises[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Colors.white12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => GetReadyScreen(exercise: e)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Text('0${i + 1}',
                    style: const TextStyle(
                        color: AppColors.lime,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5)),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name,
                          style: const TextStyle(
                              fontSize: 19, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('${e.tracks}  ·  ${e.level}',
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    size: 16, color: Colors.white38),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // just a visual card, it is not clickable
  Widget _comingSoon() {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: Colors.white.withValues(alpha: 0.22),
        radius: 22,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        child: const Column(
          children: [
            Icon(Icons.auto_awesome, color: AppColors.lime, size: 28),
            SizedBox(height: 12),
            Text('More movements coming soon',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70)),
            SizedBox(height: 4),
            Text('Planks, Lunges & Burpees in progress',
                style: TextStyle(color: Colors.white38, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 120),
        children: [
          const Text('Train',
              style: TextStyle(
                  fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text('Pick a movement, prop your phone up, step back.',
              style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 26),
          for (var i = 0; i < exercises.length; i++) _tile(context, i),
          const SizedBox(height: 4),
          _comingSoon(),
        ],
      ),
    );
  }
}