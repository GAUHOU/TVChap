import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/ui/tvchap_palette.dart';
import 'catalog_models.dart';

typedef HeroSlideData = ({
  Channel channel,
  String? bannerUrl,
  String? logoUrl,
  String? bannerDescription,
});

/// Grand carrousel de chaînes avec une image plein cadre et ses informations
/// ancrées en bas, dans le style des cartes Hero de l’application.
class HeroMirrorCarousel extends StatefulWidget {
  const HeroMirrorCarousel({
    super.key,
    required this.slides,
    required this.resolveMediaUrl,
    required this.onTapSlide,
    this.showPageIndicators = true,
  });

  final List<HeroSlideData> slides;
  final String Function(String path) resolveMediaUrl;
  final ValueChanged<Channel> onTapSlide;
  final bool showPageIndicators;

  @override
  State<HeroMirrorCarousel> createState() => _HeroMirrorCarouselState();
}

class _HeroMirrorCarouselState extends State<HeroMirrorCarousel> {
  static const _cardRadius = 16.0;
  static const _loopCenterFactor = 500;

  late final PageController _pageController;
  Timer? _autoPlayTimer;
  int _virtualPage = 0;

  int get _initialVirtualPage =>
      widget.slides.length > 1 ? widget.slides.length * _loopCenterFactor : 0;

  int get _activeSlideIndex =>
      widget.slides.isEmpty ? 0 : _virtualPage % widget.slides.length;

  @override
  void initState() {
    super.initState();
    _virtualPage = _initialVirtualPage;
    _pageController = PageController(
      viewportFraction: 0.97,
      initialPage: _virtualPage,
    );
    _startAutoPlay();
  }

  @override
  void didUpdateWidget(covariant HeroMirrorCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slides.length != widget.slides.length) {
      _virtualPage = _initialVirtualPage;
      if (_pageController.hasClients && widget.slides.isNotEmpty) {
        _pageController.jumpToPage(_virtualPage);
      }
      _startAutoPlay();
    }
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    if (widget.slides.length < 2) return;
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.animateToPage(
        _virtualPage + 1,
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _pauseAutoPlay() => _autoPlayTimer?.cancel();

  @override
  Widget build(BuildContext context) {
    final slides = widget.slides;
    if (slides.isEmpty) return const SizedBox.shrink();

    final cardWidth = MediaQuery.sizeOf(context).width * 0.96;
    final cardHeight = (cardWidth / 1.28).clamp(250.0, 460.0).toDouble();
    const indicatorsHeight = 24.0;
    final visibleDotCount = slides.length > 7 ? 7 : slides.length;
    final activeIndex = _activeSlideIndex;
    final firstVisibleDot = slides.length <= visibleDotCount
        ? 0
        : (activeIndex - visibleDotCount ~/ 2)
              .clamp(0, slides.length - visibleDotCount)
              .toInt();

    return Column(
      children: [
        SizedBox(
          height: cardHeight,
          child: OverflowBox(
            minWidth: MediaQuery.sizeOf(context).width,
            maxWidth: MediaQuery.sizeOf(context).width,
            alignment: Alignment.center,
            child: Listener(
              onPointerDown: (_) => _pauseAutoPlay(),
              onPointerUp: (_) => _startAutoPlay(),
              onPointerCancel: (_) => _startAutoPlay(),
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length > 1 ? null : 1,
                physics: const BouncingScrollPhysics(
                  parent: PageScrollPhysics(),
                ),
                onPageChanged: (index) => setState(() => _virtualPage = index),
                itemBuilder: (context, index) {
                  final slide = slides[index % slides.length];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: _HeroSlideCard(
                      slide: slide,
                      cardHeight: cardHeight,
                      cardRadius: _cardRadius,
                      resolveMediaUrl: widget.resolveMediaUrl,
                      onTap: () => widget.onTapSlide(slide.channel),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (slides.length > 1 && widget.showPageIndicators)
          SizedBox(
            height: indicatorsHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(visibleDotCount, (visibleIndex) {
                final index = firstVisibleDot + visibleIndex;
                final selected = activeIndex == index;
                return GestureDetector(
                  onTap: () {
                    final diff = index - activeIndex;
                    _pageController.animateToPage(
                      _virtualPage + diff,
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeInOutCubic,
                    );
                    _startAutoPlay();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    width: selected ? 22 : 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: selected
                          ? TvChapPalette.primary
                          : const Color(0xFFD0D6E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _HeroSlideCard extends StatelessWidget {
  const _HeroSlideCard({
    required this.slide,
    required this.cardHeight,
    required this.cardRadius,
    required this.resolveMediaUrl,
    required this.onTap,
  });

  final HeroSlideData slide;
  final double cardHeight;
  final double cardRadius;
  final String Function(String path) resolveMediaUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bannerUrl = slide.bannerUrl == null
        ? null
        : resolveMediaUrl(slide.bannerUrl!);
    final logoUrl = slide.logoUrl == null
        ? null
        : resolveMediaUrl(slide.logoUrl!);
    final bannerDescription = slide.bannerDescription?.trim();
    final description = bannerDescription?.isNotEmpty == true
        ? bannerDescription
        : slide.channel.description?.trim();

    return Material(
      color: const Color(0xFF101923),
      borderRadius: BorderRadius.circular(cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bannerUrl != null)
              Image.network(
                bannerUrl,
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 250),
                    child: child,
                  );
                },
                errorBuilder: (_, _, _) => const _HeroImageFallback(),
              )
            else
              const _HeroImageFallback(),
            if (bannerUrl == null && logoUrl != null)
              Center(
                child: Image.network(
                  logoUrl,
                  width: 150,
                  height: 105,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: cardHeight * 0.68,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0xB8101A22),
                      Color(0xF2101A22),
                    ],
                    stops: [0, 0.38, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              bottom: 21,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF12F39),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Live',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    slide.channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      height: 1.16,
                      letterSpacing: -0.35,
                    ),
                  ),
                  if (description?.isNotEmpty == true) ...[
                    const SizedBox(height: 13),
                    Text(
                      description!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFB5BEC6),
                        fontSize: 15,
                        height: 1.48,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroImageFallback extends StatelessWidget {
  const _HeroImageFallback();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF263847), Color(0xFF101923)],
      ),
    ),
  );
}
