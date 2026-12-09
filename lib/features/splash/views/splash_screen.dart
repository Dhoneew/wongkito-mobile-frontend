import 'package:flutter/material.dart';

import '../../../main.dart';
import '../../../theme/wkm_style.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../onboarding/views/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  final AuthRepository? repository;
  final Duration minDisplayDuration;

  const SplashScreen({
    super.key,
    this.repository,
    this.minDisplayDuration = const Duration(milliseconds: 1200),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final AuthViewModel viewModel;

  @override
  void initState() {
    super.initState();
    viewModel = AuthViewModel(widget.repository ?? AuthRepository());
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final results = await Future.wait<dynamic>([
      viewModel.restoreSession(),
      Future<void>.delayed(widget.minDisplayDuration),
    ]);
    if (!mounted) return;

    final restored = results[0] == true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            restored ? const MainNavigation() : const OnboardingPage(),
      ),
    );
  }

  @override
  void dispose() {
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WkmColors.orange,
      body: Center(
        child: Container(
          width: 112,
          height: 112,
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: WkmColors.background,
            shape: BoxShape.circle,
          ),
          child: Image.asset(
            'assets/images/logo wong kito.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(
                Icons.local_cafe,
                size: 65,
                color: WkmColors.orange,
              );
            },
          ),
        ),
      ),
    );
  }
}
