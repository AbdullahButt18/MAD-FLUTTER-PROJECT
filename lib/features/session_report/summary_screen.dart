import 'package:flutter/material.dart';
import '../../core/storage/session_store.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/progress_ring.dart';

class SummaryScreen extends StatefulWidget {
  final String exerciseId;
  final String exerciseName;
  final int reps;
  final int goodReps;
  final int seconds;

  const SummaryScreen({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
    required this.reps,
    required this.goodReps,
    required this.seconds,
  });

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  int get _score =>
      widget.reps == 0 ? 0 : (widget.goodReps * 100 / widget.reps).round();

  @override
  void initState() {
    super.initState();
    // save once when the screen opens (only if something was counted)
    if (widget.reps > 0) {
      SessionStore.save(SessionRecord(
        exerciseId: widget.exerciseId,
        exerciseName: widget.exerciseName,
        reps: widget.reps,
        goodReps: widget.goodReps,
        seconds: widget.seconds,
        date: DateTime.now(),
      ));
    }
  }

  String get _verdict {
    if (widget.reps == 0) return 'No reps were counted this time.';
    if (_score >= 90) return 'Excellent form. Keep it up!';
    if (_score >= 70) return 'Solid session. A little more depth next time.';
    if (_score >= 40) return 'Getting there. Slow down and focus on form.';
    return 'Form needs work. Try fewer reps, done carefully.';
  }

  String get _time {
    final m = widget.seconds ~/ 60;
    final s = widget.seconds % 60;
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text('Session complete',
                  style: TextStyle(color: Colors.white60, fontSize: 15)),
              const SizedBox(height: 4),
              Text(widget.exerciseName,
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5)),
              const SizedBox(height: 34),
              ProgressRing(
                value: _score / 100,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$_score%',
                        style: const TextStyle(
                            fontSize: 44, fontWeight: FontWeight.w800)),
                    const Text('form score',
                        style: TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  _stat('${widget.reps}', 'reps'),
                  const SizedBox(width: 12),
                  _stat('${widget.goodReps}', 'good reps'),
                  const SizedBox(width: 12),
                  _stat(_time, 'time'),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: Text(_verdict,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 16, height: 1.4)),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () =>
                    Navigator.popUntil(context, (route) => route.isFirst),
                child: const Text('Done'),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Text(
                  widget.reps > 0 ? 'Saved to your history' : 'Nothing to save',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.lime, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}