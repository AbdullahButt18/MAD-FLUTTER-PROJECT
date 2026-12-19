import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/storage/session_store.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/progress_ring.dart';
import 'exercise.dart';
import 'get_ready_screen.dart';

class TodayTab extends StatefulWidget {
  final String name;
  const TodayTab({super.key, required this.name});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _weeklyGoal = 5;

  Set<int> _doneDays = {};
  int _daysTrained = 0; // different days trained this week (max 7)

  @override
  void initState() {
    super.initState();
    _load();
    SessionStore.changes.addListener(_load);
  }

  @override
  void dispose() {
    SessionStore.changes.removeListener(_load);
    super.dispose();
  }

  // counts the different days trained since Monday of this week
  Future<void> _load() async {
    final all = await SessionStore.all();
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final done = <int>{};
    for (final s in all) {
      if (!s.date.isBefore(monday)) {
        done.add(s.date.weekday - 1);
      }
    }
    if (!mounted) return;
    setState(() {
      _doneDays = done;
      _daysTrained = done.length;
    });
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  // text under the day circles: how many days are left to reach the goal
  String get _goalText {
    final left = _weeklyGoal - _daysTrained;
    if (left <= 0) return 'Weekly goal reached';
    return left == 1
        ? '1 day left to hit your goal'
        : '$left days left to hit your goal';
  }

  Widget _dayDot(int i, int today) {
    final done = _doneDays.contains(i);
    final isToday = i == today;
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? AppColors.lime : Colors.white10,
            border: isToday && !done
                ? Border.all(color: AppColors.lime, width: 2)
                : null,
          ),
          child: done
              ? const Icon(Icons.check, size: 20, color: AppColors.navy)
              : null,
        ),
        const SizedBox(height: 6),
        Text(_days[i],
            style: TextStyle(
              fontSize: 12,
              color: isToday ? AppColors.lime : Colors.white54,
              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
            )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday - 1;
    final firstName = widget.name.trim().split(' ').first;
    final ringValue = (_daysTrained / _weeklyGoal).clamp(0.0, 1.0).toDouble();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting,
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(firstName,
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5)),
                  ],
                ),
              ),
              SvgPicture.asset('assets/images/formcheck_logo.svg', width: 46),
            ],
          ),
          const SizedBox(height: 28),
          Center(
            child: ProgressRing(
              value: ringValue,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$_daysTrained/$_weeklyGoal',
                      style: const TextStyle(
                          fontSize: 40, fontWeight: FontWeight.w800)),
                  const Text('days trained this week',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 7; i++) _dayDot(i, today)],
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              _goalText,
              style: TextStyle(
                color: _daysTrained >= _weeklyGoal
                    ? AppColors.lime
                    : Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => GetReadyScreen(exercise: exercises.first)),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 26),
            label: const Text('Start a session'),
          ),
          const SizedBox(height: 32),
          const Text("Today's movements",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          SizedBox(
            height: 170,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: exercises.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                final m = exercises[i];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => GetReadyScreen(exercise: m)),
                  ),
                  child: Container(
                    width: 150,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('0${i + 1}',
                            style: const TextStyle(
                                color: AppColors.lime,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5)),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.name,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(m.tracks,
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}