import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Shared base for every exercise counter.
abstract class RepCounter {
  int reps = 0;
  int goodReps = 0;
  String feedback = '';
  bool warning = false;
  bool lastRepGood = false;
  bool ready = false; // true once a steady starting position has been seen

  /// goes up by one each time the coach wants to SPEAK a live tip
  /// (e.g. "Go lower"), so the screen knows when to say it out loud
  int cueId = 0;

  /// the live number shown next to the rep count (e.g. "95°")
  String get metricValue;
  String get metricLabel;

  int get formScore => reps == 0 ? 0 : (goodReps * 100 / reps).round();

  void update(Pose pose);
}