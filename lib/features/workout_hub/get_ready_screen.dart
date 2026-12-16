import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../live_coach/live_coach_screen.dart';
import 'exercise.dart';

class GetReadyScreen extends StatelessWidget {
  final Exercise exercise;
  const GetReadyScreen({super.key, required this.exercise});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(exercise.name,
                  style: const TextStyle(
                      fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              const SizedBox(height: 4),
              Text('We track: ${exercise.tracks}',
                  style: const TextStyle(color: Colors.white60)),
              const SizedBox(height: 26),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.smartphone, color: AppColors.lime),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Phone setup',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text(exercise.phoneSetup,
                              style: const TextStyle(
                                  color: Colors.white70, height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const Text('What the coach checks',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              for (final c in exercise.checks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle,
                          size: 20, color: AppColors.lime),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(c,
                              style: const TextStyle(
                                  color: Colors.white70, height: 1.3))),
                    ],
                  ),
                ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => LiveCoachScreen(exercise: exercise)),
                ),
                child: const Text("I'm ready"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}