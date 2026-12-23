import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/tvchap_colors.dart';
import '../../core/ui/tvchap_icons.dart';
import '../../core/ui/tvchap_palette.dart';
import '../auth/login_screen.dart';
import '../auth/auth_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardingContent(
      image: 'assets/onboarding/onboarding1.png',
      title: 'Télévision en direct',
      description:
          'Regardez vos chaînes préférées\nen direct, où que vous soyez.',
    ),
    _OnboardingContent(
      image: 'assets/onboarding/onboarding2.png',
      title: 'Des chaînes de plusieurs pays',
      description: 'Accédez à des chaînes africaines\net internationales.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _setSystemUiStyle();
    });
  }

  void _setSystemUiStyle() {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: tvchapPrimary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: tvchapPrimary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  void _next() {
    if (_currentPage == _pages.length - 1) {
      _finish();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_currentPage];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: tvchapPrimary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: tvchapPrimary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: TvChapPalette.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: _pages.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
                _setSystemUiStyle();
              },
              itemBuilder: (context, index) =>
                  Image.asset(_pages[index].image, fit: BoxFit.cover),
            ),
            if (TvChapPalette.dark) const ColoredBox(color: Color(0x9907101F)),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    Positioned(
                      top: 12,
                      right: 20,
                      child: TextButton(
                        onPressed: _finish,
                        style: TextButton.styleFrom(
                          foregroundColor: TvChapPalette.text,
                          backgroundColor: TvChapPalette.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Passer'),
                      ),
                    ),
                    Positioned(
                      top: constraints.maxHeight * .63,
                      left: 24,
                      right: 24,
                      child: Column(
                        children: [
                          Text(
                            page.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              color: TvChapPalette.text,
                              fontSize: 22,
                              height: 1.2,
                              letterSpacing: -.55,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            page.description,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: TvChapPalette.muted,
                              fontSize: 16,
                              height: 1.4,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: constraints.maxHeight * .82,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _currentPage == 0 ? 3 : 4,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: index == (_currentPage == 0 ? 0 : 2) ? 9 : 8,
                            height: index == (_currentPage == 0 ? 0 : 2)
                                ? 9
                                : 8,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: index == (_currentPage == 0 ? 0 : 2)
                                  ? _navy
                                  : const Color(0xFFD1D5DF),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: 32,
                      child: AuthPrimaryButton(
                        label: 'Suivant',
                        icon: TvChapIcons.chevronRight,
                        onPressed: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _navy = Color(0xFF15376C);
}

class _OnboardingContent {
  const _OnboardingContent({
    required this.image,
    required this.title,
    required this.description,
  });

  final String image;
  final String title;
  final String description;
}
