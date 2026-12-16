import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Angle at point [b] formed by the lines b->a and b->c, in degrees (0-180).
double angleBetween(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
  final radians =
      math.atan2(c.y - b.y, c.x - b.x) - math.atan2(a.y - b.y, a.x - b.x);
  var degrees = (radians * 180 / math.pi).abs();
  if (degrees > 180) degrees = 360 - degrees;
  return degrees;
}

/// The four joints on one side of the body.
class SideJoints {
  final PoseLandmark shoulder;
  final PoseLandmark hip;
  final PoseLandmark knee;
  final PoseLandmark ankle;
  const SideJoints(this.shoulder, this.hip, this.knee, this.ankle);

  double get confidence => math.min(
        math.min(shoulder.likelihood, hip.likelihood),
        math.min(knee.likelihood, ankle.likelihood),
      );
}

SideJoints? _build(Pose pose, PoseLandmarkType s, PoseLandmarkType h,
    PoseLandmarkType k, PoseLandmarkType a) {
  final shoulder = pose.landmarks[s];
  final hip = pose.landmarks[h];
  final knee = pose.landmarks[k];
  final ankle = pose.landmarks[a];
  if (shoulder == null || hip == null || knee == null || ankle == null) {
    return null;
  }
  final joints = SideJoints(shoulder, hip, knee, ankle);
  return joints.confidence < 0.5 ? null : joints;
}

/// Picks whichever side of the body the camera can see better.
SideJoints? pickSide(Pose pose) {
  final left = _build(pose, PoseLandmarkType.leftShoulder,
      PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee,
      PoseLandmarkType.leftAnkle);
  final right = _build(pose, PoseLandmarkType.rightShoulder,
      PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee,
      PoseLandmarkType.rightAnkle);
  if (left == null) return right;
  if (right == null) return left;
  return left.confidence >= right.confidence ? left : right;
}