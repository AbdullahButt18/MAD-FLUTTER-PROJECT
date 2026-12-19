import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/storage/session_store.dart';
import '../../core/theme/app_theme.dart';

class ProgressTab extends StatefulWidget {
  const ProgressTab({super.key});

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  List<SessionRecord> _sessions = [];

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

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

  Future<void> _load() async {
    final all = await SessionStore.all();
    if (!mounted) return;
    setState(() => _sessions = all);
  }

  int get _totalReps => _sessions.fold<int>(0, (sum, s) => sum + s.reps);

  int get _avgScore {
    if (_sessions.isEmpty) return 0;
    final total = _sessions.fold<int>(0, (sum, s) => sum + s.score);
    return (total / _sessions.length).round();
  }

  // reps done on each of the last 7 days, oldest first
  List<(DateTime, int)> _last7() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final reps = _sessions
          .where((s) =>
              s.date.year == day.year &&
              s.date.month == day.month &&
              s.date.day == day.day)
          .fold<int>(0, (sum, s) => sum + s.reps);
      return (day, reps);
    });
  }

  Widget _statTile(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _chart() {
    final days = _last7();
    final peak = days.map((d) => d.$2).fold<int>(0, math.max);
    final maxY = math.max(10, peak) * 1.2;
    final todayIndex = 6;

    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final plotHeight = box.maxHeight - 28; // 28 = space for the letters
          return Stack(
            children: [
              Positioned.fill(
                child: BarChart(
                  BarChartData(
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final i = value.toInt();
                            final isToday = i == todayIndex;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _letters[days[i].$1.weekday - 1],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isToday
                                      ? AppColors.lime
                                      : Colors.white54,
                                  fontWeight: isToday
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < days.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: days[i].$2.toDouble(),
                              width: 18,
                              color: i == todayIndex
                                  ? AppColors.lime
                                  : AppColors.teal,
                              borderRadius: BorderRadius.circular(6),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: maxY,
                                color: Colors.white10,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              // rep numbers above the bars (nothing for days with 0 reps)
              for (var i = 0; i < days.length; i++)
                if (days[i].$2 > 0)
                  Positioned(
                    left: (i + 0.5) * box.maxWidth / days.length - 22,
                    width: 44,
                    bottom: 28 + plotHeight * (days[i].$2 / maxY) + 4,
                    child: Text(
                      '${days[i].$2}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget _historyRow(SessionRecord s) {
    final d = s.date;
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    final when =
        '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} · $hh:$mm';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.exerciseName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 3),
                Text(when,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${s.reps} reps',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text('${s.score}% form',
                  style: TextStyle(
                      fontSize: 12,
                      color: s.score >= 70
                          ? AppColors.lime
                          : Colors.orangeAccent)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = _sessions.take(20).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 120),
        children: [
          const Text('Progress',
              style: TextStyle(
                  fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text('Every session you finish is saved here.',
              style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 24),
          Row(
            children: [
              _statTile('${_sessions.length}', 'sessions'),
              const SizedBox(width: 12),
              _statTile('$_totalReps', 'total reps'),
              const SizedBox(width: 12),
              _statTile('$_avgScore%', 'avg form'),
            ],
          ),
          const SizedBox(height: 26),
          const Text('Last 7 days (reps)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _chart(),
          const SizedBox(height: 28),
          const Text('History',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No sessions yet. Finish a squat set from the Train tab and it will show up here.',
                style: TextStyle(color: Colors.white54, height: 1.4),
              ),
            )
          else
            for (final s in recent) _historyRow(s),
        ],
      ),
    );
  }
}