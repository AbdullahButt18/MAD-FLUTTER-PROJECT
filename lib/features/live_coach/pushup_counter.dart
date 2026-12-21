import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'pose_math.dart';
import 'rep_counter.dart';

class _Arm {
  final bool isLeft;
  final PoseLandmark shoulder;
  final PoseLandmark elbow;
  final PoseLandmark wrist;
  final PoseLandmark hip;
  const _Arm(this.isLeft, this.shoulder, this.elbow, this.wrist, this.hip);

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
  bool isLeft,
  PoseLandmarkType s,
  PoseLandmarkType e,
  PoseLandmarkType w,
  PoseLandmarkType h,
) {
  final shoulder = pose.landmarks[s];
  final elbow = pose.landmarks[e];
  final wrist = pose.landmarks[w];
  final hip = pose.landmarks[h];
  if (shoulder == null || elbow == null || wrist == null || hip == null) {
    return null;
  }
  return _Arm(isLeft, shoulder, elbow, wrist, hip);
}

class PushupCounter extends RepCounter {
  double elbowAngle = 180;
  double? bodyAngle; // shoulder-hip-ankle, 180 = perfectly straight

  bool _down = false;
  double _deepest = 180;

  // per-rep flags (cleared when a rep finishes)
  bool _hipsSagged = false;
  bool _sagWarned = false; // "keep your body straight" said once per rep
  bool _shallowWarned = false;

  // a half-hearted push-up (bent a bit, never reached the counting depth)
  bool _bending = false;

  bool _sagging = false; // is the body sagging right now (with hysteresis)
  int _sagFrames = 0;
  int _straightFrames = 0;
  int _steadyFrames = 0;
  int _lostFrames = 0;
  bool? _useLeft; // which arm we follow, so we do not jump between arms
  final List<double> _recent = []; // last elbow angles
  final List<double> _lineRecent = []; // last body-line angles

  static const _sagMessage = 'Keep your body straight';

  // tune these numbers if the coach feels too strict or too easy
  static const _downBelow = 105.0; // elbow below this = bottom of a rep
  static const _upAbove = 145.0; // elbow above this = back at the top
  static const _goodDepth = 95.0; // deepest elbow angle for a clean rep
  static const _bendStart = 135.0; // bending started (for half reps)
  static const _sagBelow = 148.0; // body line under this = sagging
  static const _straightAbove = 158.0; // body line over this = fixed again
  static const _framesToChange = 8; // a change must last this many frames
  static const _minConfidence = 0.5;
  static const _framesToGetReady = 12;
  static const _framesToLose = 12;

  PushupCounter() {
    feedback = 'Get into plank, side-on to the phone';
  }

  @override
  String get metricValue => '${elbowAngle.round()}°';
  @override
  String get metricLabel =>
      bodyAngle == null ? 'elbow' : 'elbow · body ${bodyAngle!.round()}°';

  void _clearRepFlags() {
    _down = false;
    _hipsSagged = false;
    _sagWarned = false;
    _shallowWarned = false;
    _bending = false;
  }

  void _reset() {
    ready = false;
    _clearRepFlags();
    _sagging = false;
    _sagFrames = 0;
    _straightFrames = 0;
    _steadyFrames = 0;
    _useLeft = null;
    _recent.clear();
    _lineRecent.clear();
    elbowAngle = 180;
    bodyAngle = null;
    feedback = 'Get into plank, side-on to the phone';
    warning = false;
  }

  double _average(List<double> values, int count) {
    final n = math.min(count, values.length);
    final part = values.sublist(values.length - n);
    return part.reduce((a, b) => a + b) / n;
  }

  // follow one arm; only switch when the other one is clearly better
  _Arm? _pickArm(_Arm? left, _Arm? right) {
    if (left == null && right == null) return null;
    if (left == null) {
      _useLeft = false;
      return right;
    }
    if (right == null) {
      _useLeft = true;
      return left;
    }
    if (_useLeft == null) {
      _useLeft = left.confidence >= right.confidence;
    } else if (_useLeft! && right.confidence > left.confidence + 0.2) {
      _useLeft = false;
    } else if (!_useLeft! && left.confidence > right.confidence + 0.2) {
      _useLeft = true;
    }
    return _useLeft! ? left : right;
  }

  // the point the body line is measured to: an ankle if visible, else a knee
  PoseLandmark? _lowerPoint(Pose pose, bool left) {
    PoseLandmark? seen(PoseLandmarkType t) {
      final l = pose.landmarks[t];
      return (l != null && l.likelihood > 0.3) ? l : null;
    }

    final sameAnkle =
        seen(left ? PoseLandmarkType.leftAnkle : PoseLandmarkType.rightAnkle);
    final otherAnkle =
        seen(left ? PoseLandmarkType.rightAnkle : PoseLandmarkType.leftAnkle);
    final sameKnee =
        seen(left ? PoseLandmarkType.leftKnee : PoseLandmarkType.rightKnee);
    final otherKnee =
        seen(left ? PoseLandmarkType.rightKnee : PoseLandmarkType.leftKnee);
    return sameAnkle ?? otherAnkle ?? sameKnee ?? otherKnee;
  }

  @override
  void update(Pose pose) {
    final left = _buildArm(
        pose,
        true,
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.leftElbow,
        PoseLandmarkType.leftWrist,
        PoseLandmarkType.leftHip);
    final right = _buildArm(
        pose,
        false,
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.rightElbow,
        PoseLandmarkType.rightWrist,
        PoseLandmarkType.rightHip);

    final arm = _pickArm(left, right);

    if (arm == null ||
        arm.confidence < _minConfidence ||
        !arm.bodyIsHorizontal) {
      _lostFrames++;
      if (_lostFrames >= _framesToLose) _reset();
      return;
    }
    _lostFrames = 0;

    // ---- measure the elbow ----
    final elbow = angleBetween(arm.shoulder, arm.elbow, arm.wrist);
    _recent.add(elbow);
    if (_recent.length > 5) _recent.removeAt(0);
    elbowAngle = _average(_recent, 5); // steady value, used for counting
    final fast = _average(_recent, 3); // quicker value, used for depth

    // ---- measure the body line (shoulder - hip - ankle/knee) ----
    final lower = _lowerPoint(pose, arm.isLeft);
    double? lineAvg;
    if (lower != null) {
      _lineRecent.add(angleBetween(arm.shoulder, arm.hip, lower));
      if (_lineRecent.length > 6) _lineRecent.removeAt(0);
      lineAvg = _average(_lineRecent, 6);
    }
    bodyAngle = lineAvg;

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

    // step 2: body-line check, live. It must stay bad (or good) for a
    // while before it changes, so the message stays calm and does not flicker
    if (lineAvg != null) {
      if (!_sagging) {
        _sagFrames = lineAvg < _sagBelow ? _sagFrames + 1 : 0;
        if (_sagFrames >= _framesToChange) {
          _sagging = true;
          _straightFrames = 0;
        }
      } else {
        _straightFrames = lineAvg > _straightAbove ? _straightFrames + 1 : 0;
        if (_straightFrames >= _framesToChange) {
          _sagging = false;
          _sagFrames = 0;
        }
      }
    }

    if (_sagging) {
      _hipsSagged = true;
      feedback = _sagMessage;
      warning = true;
      if (!_sagWarned) {
        _sagWarned = true;
        cueId++; // the screen says it out loud once
      }
    } else if (feedback == _sagMessage) {
      // body is straight again, so clear the tip
      feedback = _down ? 'Good, now push up' : 'Ready, start your push-ups';
      warning = false;
    }

    // step 3: counting
    if (!_down) {
      if (elbowAngle < _downBelow) {
        _down = true;
        _deepest = fast;
        _bending = false;
        _shallowWarned = false;
        if (feedback != _sagMessage) {
          feedback = 'Good, now push up';
          warning = false;
        }
        return;
      }

      // you bent your arms but did not go low enough to count
      if (elbowAngle < _bendStart) _bending = true;
      if (_bending && elbowAngle > _upAbove) {
        _bending = false;
        feedback = 'Go lower, bend your elbows more';
        warning = true;
        cueId++; // the screen says it out loud
      }
      return;
    }

    if (fast < _deepest) _deepest = fast;

    // you are already coming back up but never went deep enough
    if (!_shallowWarned &&
        _deepest > _goodDepth &&
        elbowAngle > _deepest + 15 &&
        feedback != _sagMessage) {
      _shallowWarned = true;
      feedback = 'Go lower next time';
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
        feedback = _sagMessage;
        warning = true;
      }
      _clearRepFlags();
    }
  }
}