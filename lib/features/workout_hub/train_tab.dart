import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'exercise.dart';
import 'get_ready_screen.dart';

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
        ],
      ),
    );
  }
}