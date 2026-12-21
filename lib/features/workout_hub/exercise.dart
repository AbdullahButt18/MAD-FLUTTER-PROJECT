import 'package:flutter/material.dart';

class Exercise {
  final String id;
  final String name;
  final String tracks;
  final String level;
  final IconData icon;
  final String phoneSetup;
  final List<String> checks;

  const Exercise({
    required this.id,
    required this.name,
    required this.tracks,
    required this.level,
    required this.icon,
    required this.phoneSetup,
    required this.checks,
  });
}

const exercises = <Exercise>[
  Exercise(
    id: 'squat',
    name: 'Squat',
    tracks: 'Knees · Hips',
    level: 'Beginner',
    icon: Icons.accessibility_new,
    phoneSetup:
        'Prop the phone upright at waist height, about 2 metres away. '
        'Stand side-on so your whole body fits in the frame.',
    checks: [
      'Knees bend to about 90° on the way down',
      'Back stays straight',
      'Stand fully up between reps',
    ],
  ),
  Exercise(
    id: 'pushup',
    name: 'Push-up',
    tracks: 'Elbows · Back',
    level: 'Intermediate',
    icon: Icons.fitness_center,
    phoneSetup:
        'Place the phone on the floor, lying sideways (landscape), about 2 '
        'metres to your side. Your head to your feet must be visible.',
    checks: [
      'Elbows bend to about 90° at the bottom',
      'Hips stay in line with shoulders',
      'Arms lock out at the top',
    ],
  ),
  Exercise(
    id: 'jack',
    name: 'Jumping jack',
    tracks: 'Arms · Legs',
    level: 'Beginner',
    icon: Icons.directions_run,
    phoneSetup:
        'Face the phone from about 2.5 metres away so both your arms and '
        'legs stay inside the frame.',
    checks: [
      'Arms reach fully overhead',
      'Feet land wider than shoulders',
      'Return to a closed stance each rep',
    ],
  ),
];