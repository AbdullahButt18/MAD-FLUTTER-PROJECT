import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'pose_math.dart';
import 'rep_counter.dart';

class _Arm {
  final PoseLandmark shoulder;
  final PoseLandmark elbow;
  final PoseLandmark wrist;
  final PoseLandmark hip;
  final PoseLandmark? ankle;
  const _Arm(this.shoulder, this.elbow, this.wrist, this.hip, this.ankle);

  double get confidence => math.min(
        math.min(shoulder.likelihood, elbow.likelihood),
        math.min(wrist.likelihood, hip.likelihood),
      );

  // in a push-up the body lies sideways, not up and down
  bool get bodyIsHorizontal =>
      (shoulder.x - hip.x).abs() > (shoulder.y - hip.y).abs();
}

_Arm? _buildArm(
  Pose pose,
  PoseLandmarkType s,
  PoseLandmarkType e,
  PoseLandmarkType w,
  PoseLandmarkType h,
  PoseLandmarkType a,
) {
  final shoulder = pose.landmarks[s];
  final elbow = pose.landmarks[e];
  final wrist = pose.landmarks[w];
  final hip = pose.landmarks[h];
  if (shoulder == null || elbow == null || wrist == null || hip == null) {
    return null;
  }
  final ankle = pose.landmarks[a];
  return _Arm(shoulder, elbow, wrist, hip,
      (ankle != null && ankle.likelihood > 0.5) ? ankle : null);
}

class PushupCounter extends RepCounter {
  double elbowAngle = 180;

  bool _down = false;
  double _deepest = 180;
  bool _hipsSagged = false;
  int _steadyFrames = 0;
  int _lostFrames = 0;
  final List<double> _recent = [];

  // tune these numbers if the coach feels too strict or too easy
  static const _downBelow = 100.0;
  static const _upAbove = 150.0;
  static const _goodDepth = 90.0;
  static const _minBodyLine = 150.0; // shoulder-hip-ankle should stay straight
  static const _minConfidence = 0.6;
  static const _framesToGetReady = 12;
  static const _framesToLose = 10;

  PushupCounter() {
    feedback = 'Get into plank, side-on to the phone';
  }

  @override
  String get metricValue => '${elbowAngle.round()}°';
  @override
  String get metricLabel => 'elbow';

  void _reset() {
    ready = false;
    _down = false;
    _steadyFrames = 0;
    _recent.clear();
    elbowAngle = 180;
    feedback = 'Get into plank, side-on to the phone';
    warning = false;
  }

  @override
  void update(Pose pose) {
    final left = _buildArm(
        pose,
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.leftElbow,
        PoseLandmarkType.leftWrist,
        PoseLandmarkType.leftHip,
        PoseLandmarkType.leftAnkle);
    final right = _buildArm(
        pose,
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.rightElbow,
        PoseLandmarkType.rightWrist,
        PoseLandmarkType.rightHip,
        PoseLandmarkType.rightAnkle);

    final _Arm? arm = left == null
        ? right
        : right == null
            ? left
            : (left.confidence >= right.confidence ? left : right);

    if (arm == null ||
        arm.confidence < _minConfidence ||
        !arm.bodyIsHorizontal) {
      _lostFrames++;
      if (_lostFrames >= _framesToLose) _reset();
      return;
    }
    _lostFrames = 0;

    final elbow = angleBetween(arm.shoulder, arm.elbow, arm.wrist);
    final ankle = arm.ankle;
    final bodyLine =
        ankle == null ? null : angleBetween(arm.shoulder, arm.hip, ankle);

    _recent.add(elbow);
    if (_recent.length > 5) _recent.removeAt(0);
    elbowAngle = _recent.reduce((a, b) => a + b) / _recent.length;

    // step 1: wait for a steady plank with straight arms
    if (!ready) {
      _steadyFrames = elbowAngle > _upAbove ? _steadyFrames + 1 : 0;
      if (_steadyFrames >= _framesToGetReady) {
        ready = true;
        feedback = 'Ready, start your push-ups';
        warning = false;
      }
      return;
    }

    // step 2: counting
    if (!_down) {
      if (elbowAngle < _downBelow) {
        _down = true;
        _deepest = elbowAngle;
        _hipsSagged = false;
        feedback = 'Good, now push up';
        warning = false;
      }
      return;
    }

    if (elbowAngle < _deepest) _deepest = elbowAngle;
    if (bodyLine != null && bodyLine < _minBodyLine) {
      _hipsSagged = true;
      feedback = 'Keep your body straight';
      warning = true;
    }

    if (elbowAngle > _upAbove) {
      reps++;
      final deepEnough = _deepest <= _goodDepth;
      lastRepGood = deepEnough && !_hipsSagged;
      if (lastRepGood) {
        goodReps++;
        feedback = 'Great rep!';
        warning = false;
      } else if (!deepEnough) {
        feedback = 'Go lower next time';
        warning = true;
      } else {
        feedback = 'Keep your body straight';
        warning = true;
      }
      _down = false;
    }
  }
}