import 'package:flutter/material.dart';
import '../../core/storage/session_store.dart';
import '../../core/storage/user_store.dart';
import '../../core/theme/app_theme.dart';
import '../auth/login_screen.dart';

class ProfileTab extends StatefulWidget {
  final String name;
  const ProfileTab({super.key, required this.name});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  UserProfile? _profile;
  List<SessionRecord> _sessions = [];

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
    final profile = await UserStore.currentProfile();
    final sessions = await SessionStore.all();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _sessions = sessions;
    });
  }

  Future<void> _logout() async {
    await UserStore.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ---------- personal bests ----------

  int get _bestScore =>
      _sessions.fold<int>(0, (best, s) => s.score > best ? s.score : best);

  int get _mostReps =>
      _sessions.fold<int>(0, (best, s) => s.reps > best ? s.reps : best);

  int get _longestSeconds =>
      _sessions.fold<int>(0, (best, s) => s.seconds > best ? s.seconds : best);

  String get _longestText {
    final sec = _longestSeconds;
    if (sec == 0) return '-';
    final m = sec ~/ 60;
    final s = sec % 60;
    return m > 0 ? '${m}m ${s}s' : '${s}s';
  }

  // the exercise you have done in the most sessions
  String get _favourite {
    if (_sessions.isEmpty) return '-';
    final counts = <String, int>{};
    for (final s in _sessions) {
      counts[s.exerciseName] = (counts[s.exerciseName] ?? 0) + 1;
    }
    String best = '';
    int bestCount = 0;
    counts.forEach((name, c) {
      if (c > bestCount) {
        best = name;
        bestCount = c;
      }
    });
    return best;
  }

  // ---------- calendar ----------

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Set<DateTime> get _trainedDays => _sessions.map((s) => _dayOnly(s.date)).toSet();

  // Monday of the week that started 3 weeks before this week
  DateTime get _calendarStart {
    final today = _dayOnly(DateTime.now());
    final monday = DateTime(today.year, today.month, today.day - (today.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day - 21);
  }

  String _short(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  Widget _dayCell(DateTime day, DateTime today, Set<DateTime> trained) {
    final isFuture = day.isAfter(today);
    final isTrained = trained.contains(day);
    final isToday = day == today;

    Color bg;
    Color fg;
    FontWeight weight = FontWeight.normal;
    if (isFuture) {
      bg = Colors.white.withValues(alpha: 0.04);
      fg = Colors.white24;
    } else if (isTrained) {
      bg = AppColors.lime;
      fg = AppColors.navy;
      weight = FontWeight.w800;
    } else {
      bg = Colors.white.withValues(alpha: 0.09);
      fg = Colors.white54;
    }

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3.5),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(9),
              border: isToday ? Border.all(color: Colors.white, width: 2) : null,
            ),
            child: Text('${day.day}',
                style: TextStyle(color: fg, fontSize: 12, fontWeight: weight)),
          ),
        ),
      ),
    );
  }

  Widget _legend(Color color, String label, {bool outline = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: outline ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(3),
            border: outline ? Border.all(color: color, width: 1.6) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }

  Widget _calendarCard() {
    final today = _dayOnly(DateTime.now());
    final start = _calendarStart;
    final trained = _trainedDays;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _boxDecoration(),
      child: Column(
        children: [
          // weekday names
          Row(
            children: [
              for (final d in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 11)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          // four weeks, one row each (oldest on top, this week at the bottom)
          for (var w = 0; w < 4; w++)
            Row(
              children: [
                for (var d = 0; d < 7; d++)
                  _dayCell(
                    DateTime(start.year, start.month, start.day + w * 7 + d),
                    today,
                    trained,
                  ),
              ],
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              const SizedBox(width: 4),
              _legend(AppColors.lime, 'Trained'),
              const SizedBox(width: 14),
              _legend(Colors.white24, 'Rest day'),
              const SizedBox(width: 14),
              _legend(Colors.white, 'Today', outline: true),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- small helpers ----------

  BoxDecoration _boxDecoration() => BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      );

  Widget _bestRow(String label, String value,
      {bool highlight = false, bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: highlight ? AppColors.lime : Colors.white)),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(text,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          if (trailing != null)
            Text(trailing,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?.name ?? widget.name;
    final email = _profile?.email ?? '';
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final start = _calendarStart;
    final end = DateTime(start.year, start.month, start.day + 27);
    final hasData = _sessions.isNotEmpty;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 120),
        children: [
          const Text('Profile',
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          const SizedBox(height: 18),

          // ----- name card -----
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white12),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.teal, Color(0xFF12315A)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 29,
                      backgroundColor: Colors.white,
                      child: Text(initial,
                          style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 26,
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 21, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Goal: ${_profile?.goal ?? '...'}',
                    style: const TextStyle(
                        color: AppColors.lime,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
              ],
            ),
          ),

          // ----- personal bests -----
          _sectionTitle('Personal bests'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            decoration: _boxDecoration(),
            child: Column(
              children: [
                _bestRow('Best form score', hasData ? '$_bestScore%' : '-',
                    highlight: true),
                _bestRow('Most reps in a session', hasData ? '$_mostReps' : '-'),
                _bestRow('Longest session', _longestText),
                _bestRow('Favourite exercise', _favourite, last: true),
              ],
            ),
          ),

          // ----- last 4 weeks -----
          _sectionTitle('Last 4 weeks',
              trailing: '${_short(start)} - ${_short(end)}'),
          _calendarCard(),

          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
            ),
          ),
        ],
      ),
    );
  }
}