import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../../core/theme/app_theme.dart';

class SkeletonPainter extends CustomPainter {
  final Pose pose;
  final Size imageSize;
  final InputImageRotation rotation;
  final bool mirror;

  SkeletonPainter({
    required this.pose,
    required this.imageSize,
    required this.rotation,
    required this.mirror,
  });

  // the 12 joints we care about
  static const tracked = <PoseLandmarkType>[
    PoseLandmarkType.leftShoulder,
    PoseLandmarkType.rightShoulder,
    PoseLandmarkType.leftElbow,
    PoseLandmarkType.rightElbow,
    PoseLandmarkType.leftWrist,
    PoseLandmarkType.rightWrist,
    PoseLandmarkType.leftHip,
    PoseLandmarkType.rightHip,
    PoseLandmarkType.leftKnee,
    PoseLandmarkType.rightKnee,
    PoseLandmarkType.leftAnkle,
    PoseLandmarkType.rightAnkle,
  ];

  // which joints are joined by a line
  static const _bones = <(PoseLandmarkType, PoseLandmarkType)>[
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow),
    (PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow),
    (PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftHip, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee),
    (PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle),
    (PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee),
    (PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // the camera image is sideways, so width and height swap for 90/270
    final sideways = rotation == InputImageRotation.rotation90deg ||
        rotation == InputImageRotation.rotation270deg;
    final src = sideways ? Size(imageSize.height, imageSize.width) : imageSize;

    Offset? point(PoseLandmarkType t) {
      final l = pose.landmarks[t];
      if (l == null || l.likelihood < 0.5) return null;
      var dx = l.x / src.width * size.width;
      final dy = l.y / src.height * size.height;
      if (mirror) dx = size.width - dx; // selfie camera is mirrored
      return Offset(dx, dy);
    }

    final bonePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final b in _bones) {
      final a = point(b.$1);
      final c = point(b.$2);
      if (a != null && c != null) canvas.drawLine(a, c, bonePaint);
    }

    final jointPaint = Paint()..color = AppColors.lime;
    for (final t in tracked) {
      final p = point(t);
      if (p != null) canvas.drawCircle(p, 7, jointPaint);
    }
  }

  @override
  bool shouldRepaint(SkeletonPainter old) => old.pose != pose;
}

/// Cleans up the pose before it is DRAWN (the rep counters still get the
/// raw pose, so counting is not affected).
///  - hides joints the model is not sure about,
///  - hides the whole skeleton if too few joints are sure (no "mixed up" lines),
///  - smooths every joint so it does not jiggle.
class PoseSmoother {
  static const _minShown = 0.65; // joint must be at least this sure
  static const _minJoints = 4; // fewer sure joints = draw nothing
  static const _smoothing = 0.5; // 0 = frozen, 1 = no smoothing
  static const _jump = 120.0; // bigger move than this (px) = snap, not glide

  final Map<PoseLandmarkType, Offset> _last = {};

  void reset() => _last.clear();

  Pose? smooth(Pose pose) {
    final kept = <PoseLandmarkType, PoseLandmark>{};
    for (final t in SkeletonPainter.tracked) {
      final l = pose.landmarks[t];
      if (l == null || l.likelihood < _minShown) {
        _last.remove(t);
        continue;
      }
      var x = l.x;
      var y = l.y;
      final old = _last[t];
      if (old != null && (Offset(x, y) - old).distance < _jump) {
        x = old.dx + (x - old.dx) * _smoothing;
        y = old.dy + (y - old.dy) * _smoothing;
      }
      _last[t] = Offset(x, y);
      kept[t] = PoseLandmark(
        type: t,
        x: x,
        y: y,
        z: l.z,
        likelihood: l.likelihood,
      );
    }
    if (kept.length < _minJoints) {
      _last.clear();
      return null;
    }
    return Pose(landmarks: kept);
  }
}