import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/tvchap_colors.dart';
import '../auth/auth_state.dart';
import '../auth/login_screen.dart';
import '../catalog/catalog_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _routeFromSplash();
  }

  Future<void> _routeFromSplash() async {
    final restoreSession = AuthState.instance.restoreSession();
    await Future.wait([
      restoreSession,
      Future<void>.delayed(const Duration(milliseconds: 1200)),
    ]);
    if (!mounted) return;
    if (AuthState.instance.accessToken != null) {
      final phone = AuthState.instance.currentUser?['phone_number'] as String?;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => CatalogScreen(phoneNumber: phone),
        ),
      );
      return;
    }
    if (AuthState.instance.hasAuthenticatedBefore ||
        AuthState.instance.sessionStorageUnavailable) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: tvchapPrimary,
        systemNavigationBarColor: tvchapPrimary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FD),
        body: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/splash/splash.png', fit: BoxFit.cover),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) => Column(
                    children: [
                      SizedBox(height: constraints.maxHeight * .475),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          'La télévision en direct,\npartout avec vous',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF10213F),
                            fontSize: 18,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(
                        width: 31,
                        height: 31,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Color(0xFF183B73),
                          backgroundColor: Color(0xFFCAD6E8),
                        ),
                      ),
                      const SizedBox(height: 11),
                      const Text(
                        'Chargement en cours…',
                        style: TextStyle(
                          color: Color(0xFF10213F),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: constraints.maxHeight * .095),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
