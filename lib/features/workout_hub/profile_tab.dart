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

  int get _totalReps => _sessions.fold<int>(0, (sum, s) => sum + s.reps);

  int get _bestScore =>
      _sessions.fold<int>(0, (best, s) => s.score > best ? s.score : best);

  String get _trainingTime {
    final total = _sessions.fold<int>(0, (sum, s) => sum + s.seconds);
    final m = total ~/ 60;
    final s = total % 60;
    return m > 0 ? '${m}m ${s}s' : '${s}s';
  }

  Widget _tile(String value, String label) {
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
                    fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _infoCard({required String title, required List<String> lines}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child:
                        Icon(Icons.circle, size: 7, color: AppColors.lime),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(line,
                        style: const TextStyle(
                            color: Colors.white70, height: 1.35)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?.name ?? widget.name;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 120),
        children: [
          const Text('Profile',
              style: TextStyle(
                  fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(height: 22),
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.lime,
                child: Text(initial,
                    style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 30,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(_profile?.email ?? '',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 13)),
                    const SizedBox(height: 8),
                    Text('Goal: ${_profile?.goal ?? '...'}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.lime)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              _tile('${_sessions.length}', 'sessions'),
              const SizedBox(width: 12),
              _tile('$_totalReps', 'total reps'),
              const SizedBox(width: 12),
              _tile('$_bestScore%', 'best form'),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Text('Total training time: $_trainingTime',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
          ),
          const SizedBox(height: 26),
          _infoCard(
            title: 'How your form score works',
            lines: const [
              'The camera finds 33 points on your body, and the app uses the joints.',
              'It measures angles between joints, like the knee in a squat.',
              'A rep is clean when you go deep enough and keep your posture straight.',
              'Form score = clean reps divided by total reps.',
            ],
          ),
          const SizedBox(height: 26),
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