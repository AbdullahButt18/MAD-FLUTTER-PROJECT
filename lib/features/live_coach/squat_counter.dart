import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'pose_math.dart';
import 'rep_counter.dart';

enum SquatPhase { up, down }

class SquatCounter extends RepCounter {
  SquatPhase phase = SquatPhase.up;
  double kneeAngle = 180;

  double _deepest = 180;
  bool _backLeaningTooFar = false;
  int _steadyFrames = 0;
  int _lostFrames = 0;
  final List<double> _recent = [];

  // tune these numbers if the coach feels too strict or too easy
  static const _downBelow = 120.0;
  static const _upAbove = 160.0;
  static const _goodDepth = 100.0;
  static const _minBackAngle = 55.0;
  static const _minConfidence = 0.65;
  static const _framesToGetReady = 12; // about one second of steady standing
  static const _framesToLose = 10; // about one second without a body

  SquatCounter() {
    feedback = 'Stand tall so I can see you';
  }

  @override
  String get metricValue => '${kneeAngle.round()}°';
  @override
  String get metricLabel => 'knee';

  bool _looksLikeABody(SideJoints j) {
    return j.confidence >= _minConfidence &&
        j.shoulder.y < j.hip.y &&
        j.knee.y < j.ankle.y;
  }

  void _reset() {
    ready = false;
    phase = SquatPhase.up;
    _steadyFrames = 0;
    _recent.clear();
    kneeAngle = 180;
    feedback = 'Stand tall so I can see you';
    warning = false;
  }

  @override
  void update(Pose pose) {
    final joints = pickSide(pose);

    if (joints == null || !_looksLikeABody(joints)) {
      _lostFrames++;
      if (_lostFrames >= _framesToLose) _reset();
      return;
    }
    _lostFrames = 0;

    final knee = angleBetween(joints.hip, joints.knee, joints.ankle);
    final back = angleBetween(joints.shoulder, joints.hip, joints.knee);

    _recent.add(knee);
    if (_recent.length > 5) _recent.removeAt(0);
    kneeAngle = _recent.reduce((a, b) => a + b) / _recent.length;

    if (!ready) {
      _steadyFrames = kneeAngle > _upAbove ? _steadyFrames + 1 : 0;
      if (_steadyFrames >= _framesToGetReady) {
        ready = true;
        feedback = 'Ready, start squatting';
        warning = false;
      }
      return;
    }

    if (phase == SquatPhase.up) {
      if (kneeAngle < _downBelow) {
        phase = SquatPhase.down;
        _deepest = kneeAngle;
        _backLeaningTooFar = false;
        feedback = 'Good, now push up';
        warning = false;
      }
      return;
    }

    if (kneeAngle < _deepest) _deepest = kneeAngle;
    if (back < _minBackAngle) {
      _backLeaningTooFar = true;
      feedback = 'Keep your chest up';
      warning = true;
    }

    if (kneeAngle > _upAbove) {
      reps++;
      final deepEnough = _deepest <= _goodDepth;
      lastRepGood = deepEnough && !_backLeaningTooFar;
      if (lastRepGood) {
        goodReps++;
        feedback = 'Great rep!';
        warning = false;
      } else if (!deepEnough) {
        feedback = 'Go lower next time';
        warning = true;
      } else {
        feedback = 'Keep your chest up';
        warning = true;
      }
      phase = SquatPhase.up;
    }
  }
}