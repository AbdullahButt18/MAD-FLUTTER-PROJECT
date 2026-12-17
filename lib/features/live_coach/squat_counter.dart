import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'pose_math.dart';
import 'rep_counter.dart';

enum SquatPhase { up, down }

class SquatCounter extends RepCounter {
  SquatPhase phase = SquatPhase.up;
  double kneeAngle = 180;

  double _deepest = 180;
  bool _backLeaningTooFar = false;
  int _leanFrames = 0;
  int _steadyFrames = 0;
  int _lostFrames = 0;
  final List<double> _recent = [];

  // tune these numbers if the coach feels too strict or too easy
  static const _downBelow = 120.0;
  static const _upAbove = 160.0;
  static const _goodDepth = 100.0;
  // torso lean is measured from straight up. A normal deep squat leans
  // about 40-55 degrees, so only warn on a really rounded/forward fold.
  static const _maxTorsoLean = 75.0;
  static const _leanFramesToWarn = 6; // must stay too far for ~0.5 s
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
    // how far the torso leans from vertical (0 = upright, 90 = flat)
    final dx = (joints.shoulder.x - joints.hip.x).abs();
    final dy = (joints.shoulder.y - joints.hip.y).abs();
    final lean = math.atan2(dx, dy) * 180 / math.pi;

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
        _leanFrames = 0;
        feedback = 'Good, now push up';
        warning = false;
      }
      return;
    }

    if (kneeAngle < _deepest) _deepest = kneeAngle;
    if (lean > _maxTorsoLean) {
      _leanFrames++;
      if (_leanFrames >= _leanFramesToWarn) {
        _backLeaningTooFar = true;
        feedback = 'Keep your chest up';
        warning = true;
      }
    } else {
      _leanFrames = 0;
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