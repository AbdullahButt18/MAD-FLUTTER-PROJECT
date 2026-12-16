import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'rep_counter.dart';

class JackCounter extends RepCounter {
  bool _open = false;
  bool _armsReached = false;
  bool _legsReached = false;
  int _steadyFrames = 0;
  int _lostFrames = 0;

  // all distances are measured in "shoulder widths", so it works at any distance
  static const _armsHighAbove = 0.6; // wrists this far above the shoulders
  static const _armsDownBelow = 0.9; // wrists this far below the shoulders
  static const _legsWide = 1.7; // ankle gap when feet are apart
  static const _legsClosed = 1.0; // ankle gap when feet are together
  static const _minConfidence = 0.5;
  static const _framesToGetReady = 12;
  static const _framesToLose = 10;

  JackCounter() {
    feedback = 'Stand tall, arms down, feet together';
  }

  @override
  String get metricValue => _open ? 'OPEN' : 'CLOSED';
  @override
  String get metricLabel => 'stance';

  void _reset() {
    ready = false;
    _open = false;
    _steadyFrames = 0;
    feedback = 'Stand tall, arms down, feet together';
    warning = false;
  }

  @override
  void update(Pose pose) {
    PoseLandmark? lm(PoseLandmarkType t) {
      final l = pose.landmarks[t];
      return (l == null || l.likelihood < _minConfidence) ? null : l;
    }

    final ls = lm(PoseLandmarkType.leftShoulder);
    final rs = lm(PoseLandmarkType.rightShoulder);
    final lw = lm(PoseLandmarkType.leftWrist);
    final rw = lm(PoseLandmarkType.rightWrist);
    final la = lm(PoseLandmarkType.leftAnkle);
    final ra = lm(PoseLandmarkType.rightAnkle);
    final lh = lm(PoseLandmarkType.leftHip);
    final rh = lm(PoseLandmarkType.rightHip);

    if (ls == null ||
        rs == null ||
        lw == null ||
        rw == null ||
        la == null ||
        ra == null ||
        lh == null ||
        rh == null) {
      _lostFrames++;
      if (_lostFrames >= _framesToLose) _reset();
      return;
    }

    final shoulderWidth = (ls.x - rs.x).abs();
    final shoulderY = (ls.y + rs.y) / 2;
    final hipY = (lh.y + rh.y) / 2;
    final wristY = (lw.y + rw.y) / 2;

    // need a front-facing, upright body
    if (shoulderWidth < 1 || shoulderY >= hipY) {
      _lostFrames++;
      if (_lostFrames >= _framesToLose) _reset();
      return;
    }
    _lostFrames = 0;

    final armsHigh = wristY < shoulderY - _armsHighAbove * shoulderWidth;
    final armsDown = wristY > shoulderY + _armsDownBelow * shoulderWidth;
    final ankleGap = (la.x - ra.x).abs() / shoulderWidth;
    final legsWide = ankleGap > _legsWide;
    final legsClosed = ankleGap < _legsClosed;

    // step 1: wait for a steady "closed" stance
    if (!ready) {
      _steadyFrames = (armsDown && legsClosed) ? _steadyFrames + 1 : 0;
      if (_steadyFrames >= _framesToGetReady) {
        ready = true;
        feedback = 'Ready, start jumping';
        warning = false;
      }
      return;
    }

    // step 2: closed -> open
    if (!_open) {
      if (armsHigh || legsWide) {
        _open = true;
        _armsReached = armsHigh;
        _legsReached = legsWide;
        feedback = 'Keep going';
        warning = false;
      }
      return;
    }

    // open -> back to closed = one rep
    if (armsHigh) _armsReached = true;
    if (legsWide) _legsReached = true;

    if (armsDown && legsClosed) {
      reps++;
      lastRepGood = _armsReached && _legsReached;
      if (lastRepGood) {
        goodReps++;
        feedback = 'Great rep!';
        warning = false;
      } else if (!_armsReached) {
        feedback = 'Reach your arms higher';
        warning = true;
      } else {
        feedback = 'Jump your feet wider';
        warning = true;
      }
      _open = false;
    }
  }
}