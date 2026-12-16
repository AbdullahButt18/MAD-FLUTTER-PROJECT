import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/storage/user_store.dart';
import '../auth/login_screen.dart';
import '../workout_hub/app_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  // show the logo for a moment while checking for a saved login
  Future<void> _decide() async {
    final nameFuture = UserStore.savedLoginName();
    await Future.delayed(const Duration(milliseconds: 2500));
    final name = await nameFuture;
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            name == null ? const LoginScreen() : AppShell(name: name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.5, end: 1.0),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.elasticOut,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset('assets/images/formcheck_logo.svg', width: 140),
              const SizedBox(height: 20),
              const Text(
                'FormCheck',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text('Train smart. Move right.'),
            ],
          ),
        ),
      ),
    );
  }
}