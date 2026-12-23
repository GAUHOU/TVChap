import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../core/ui/tvchap_icons.dart';
import '../../core/ui/tvchap_palette.dart';
import 'catalog_models.dart';

typedef HeroSlideData = ({
  Channel channel,
  String? bannerUrl,
  String? logoUrl,
  String? bannerDescription,
});

/// Carrousel Hero avec effet miroir animé, perspective 3D fluide et reflet lumineux.
class HeroMirrorCarousel extends StatefulWidget {
  const HeroMirrorCarousel({
    super.key,
    required this.slides,
    required this.resolveMediaUrl,
    required this.onTapSlide,
    this.showChannelName = true,
    this.showChannelLogo = false,
    this.showPlayButton = false,
    this.showPageIndicators = true,
    this.onPlay,
  });

  final List<HeroSlideData> slides;
  final String Function(String path) resolveMediaUrl;
  final ValueChanged<Channel> onTapSlide;
  final bool showChannelName;
  final bool showChannelLogo;
  final bool showPlayButton;
  final bool showPageIndicators;
  final VoidCallback? onPlay;

  @override
  State<HeroMirrorCarousel> createState() => _HeroMirrorCarouselState();
}

class _HeroMirrorCarouselState extends State<HeroMirrorCarousel>
    with SingleTickerProviderStateMixin {
  Color get _blue => TvChapPalette.primary;
  static const _cardHeight = 218.0;
  static const _reflectionHeight = 22.0;
  static const _cardRadius = 10.0;
  static const _loopCenterFactor = 500;

  late final PageController _pageController;
  late final AnimationController _sheenController;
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
    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6200),
    )..repeat();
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
    _sheenController.dispose();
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
        duration: const Duration(milliseconds: 1150),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _pauseAutoPlay() => _autoPlayTimer?.cancel();

  @override
  Widget build(BuildContext context) {
    final slides = widget.slides;
    if (slides.isEmpty) return const SizedBox.shrink();

    final activeIndex = _activeSlideIndex;
    final visibleDotCount = slides.length > 7 ? 7 : slides.length;
    final firstVisibleDot = slides.length <= visibleDotCount
        ? 0
        : (activeIndex - visibleDotCount ~/ 2)
              .clamp(0, slides.length - visibleDotCount)
              .toInt();

    return Column(
      children: [
        SizedBox(
          height: _cardHeight + _reflectionHeight + 4,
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
                itemBuilder: (context, index) => AnimatedBuilder(
                  animation: _pageController,
                  builder: (context, _) {
                    final page =
                        _pageController.hasClients &&
                            _pageController.position.haveDimensions
                        ? (_pageController.page ?? _virtualPage.toDouble())
                        : _virtualPage.toDouble();
                    final delta = (page - index).clamp(-1.0, 1.0);
                    final absDelta = delta.abs();
                    final scale = 1.0 - (absDelta * 0.065);
                    final verticalLift = absDelta * 7.0;
                    final rotationY = delta * 0.075;
                    final opacity = (1.0 - (absDelta * 0.25)).clamp(0.0, 1.0);
                    final isFocused = absDelta < 0.35;
                    final slide = slides[index % slides.length];

                    return Transform.translate(
                      offset: Offset(0, verticalLift),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0014)
                          ..rotateY(rotationY)
                          ..scaleByDouble(scale, scale, 1.0, 1.0),
                        child: Opacity(
                          opacity: opacity,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: _MirrorSlideCard(
                              slide: slide,
                              cardHeight: _cardHeight,
                              reflectionHeight: _reflectionHeight,
                              cardRadius: _cardRadius,
                              focusFactor: 1.0 - absDelta,
                              showSheen: isFocused,
                              sheenAnimation: _sheenController,
                              resolveMediaUrl: widget.resolveMediaUrl,
                              onTap: () => widget.onTapSlide(slide.channel),
                              showChannelName: widget.showChannelName,
                              showChannelLogo: widget.showChannelLogo,
                              showPlayButton: widget.showPlayButton,
                              onPlay: widget.onPlay,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        if (slides.length > 1 && widget.showPageIndicators)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(visibleDotCount, (visibleIndex) {
              final index = firstVisibleDot + visibleIndex;
              final selected = activeIndex == index;
              return GestureDetector(
                onTap: () {
                  final diff = index - activeIndex;
                  _pageController.animateToPage(
                    _virtualPage + diff,
                    duration: const Duration(milliseconds: 950),
                    curve: Curves.easeInOutCubic,
                  );
                  _startAutoPlay();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  width: selected ? 22 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: selected ? _blue : const Color(0xFFD0D6E2),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: _blue.withValues(alpha: 0.28),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }),
          ),
      ],
    );
  }
}

class _MirrorSlideCard extends StatelessWidget {
  const _MirrorSlideCard({
    required this.slide,
    required this.cardHeight,
    required this.reflectionHeight,
    required this.cardRadius,
    required this.focusFactor,
    required this.showSheen,
    required this.sheenAnimation,
    required this.resolveMediaUrl,
    required this.onTap,
    required this.showChannelName,
    required this.showChannelLogo,
    required this.showPlayButton,
    required this.onPlay,
  });

  final HeroSlideData slide;
  final double cardHeight;
  final double reflectionHeight;
  final double cardRadius;
  final double focusFactor;
  final bool showSheen;
  final Animation<double> sheenAnimation;
  final String Function(String path) resolveMediaUrl;
  final VoidCallback onTap;
  final bool showChannelName;
  final bool showChannelLogo;
  final bool showPlayButton;
  final VoidCallback? onPlay;

  static const _navy = Color(0xFF102A55);
  @override
  Widget build(BuildContext context) {
    final bannerUrl = slide.bannerUrl == null
        ? null
        : resolveMediaUrl(slide.bannerUrl!);
    final logoUrl = slide.logoUrl == null
        ? null
        : resolveMediaUrl(slide.logoUrl!);
    final description = slide.bannerDescription;

    final cardVisual = _CardVisual(
      channel: slide.channel,
      bannerUrl: bannerUrl,
      logoUrl: logoUrl,
      description: description,
      cardRadius: cardRadius,
      showSheen: showSheen,
      sheenAnimation: sheenAnimation,
      showChannelName: showChannelName,
      showChannelLogo: showChannelLogo,
      showPlayButton: showPlayButton,
      onPlay: onPlay,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: cardHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(cardRadius),
            boxShadow: [
              BoxShadow(
                color: _navy.withValues(alpha: 0.14 + 0.10 * focusFactor),
                blurRadius: 18 + 8 * focusFactor,
                offset: const Offset(0, 10),
                spreadRadius: -4,
              ),
            ],
          ),
          child: Material(
            color: TvChapPalette.surfaceRaised,
            borderRadius: BorderRadius.circular(cardRadius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(onTap: onTap, child: cardVisual),
          ),
        ),
        const SizedBox(height: 2),
        // Reflet miroir animé sous la carte
        IgnorePointer(
          child: ClipRect(
            child: SizedBox(
              height: reflectionHeight,
              width: double.infinity,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x52FFFFFF),
                    Color(0x18FFFFFF),
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.55, 1.0],
                ).createShader(bounds),
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 1.5, sigmaY: 2.2),
                  child: Transform(
                    alignment: Alignment.topCenter,
                    transform: Matrix4.diagonal3Values(1.0, -0.30, 1.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(cardRadius),
                      child: SizedBox(
                        height: cardHeight,
                        child: _CardVisual(
                          channel: slide.channel,
                          bannerUrl: bannerUrl,
                          logoUrl: logoUrl,
                          description: null,
                          cardRadius: cardRadius,
                          showSheen: showSheen,
                          sheenAnimation: sheenAnimation,
                          isReflection: true,
                          showChannelName: false,
                          showChannelLogo: false,
                          showPlayButton: false,
                          onPlay: null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CardVisual extends StatelessWidget {
  const _CardVisual({
    required this.channel,
    required this.bannerUrl,
    required this.logoUrl,
    required this.description,
    required this.cardRadius,
    required this.showSheen,
    required this.sheenAnimation,
    required this.showChannelName,
    required this.showChannelLogo,
    required this.showPlayButton,
    required this.onPlay,
    this.isReflection = false,
  });

  final Channel channel;
  final String? bannerUrl;
  final String? logoUrl;
  final String? description;
  final double cardRadius;
  final bool showSheen;
  final Animation<double> sheenAnimation;
  final bool showChannelName;
  final bool showChannelLogo;
  final bool showPlayButton;
  final VoidCallback? onPlay;
  final bool isReflection;

  static const _navy = Color(0xFF102A55);
  static const _blue = Color(0xFF183D77);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (bannerUrl != null)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1B3B73), Color(0xFF2B6CB0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
        if (bannerUrl != null)
          Positioned.fill(
            child: Image.network(
              bannerUrl!,
              fit: BoxFit.cover,
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded) return child;
                return AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOut,
                  child: child,
                );
              },
              errorBuilder: (_, _, _) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1B3B73), Color(0xFF2B6CB0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),
        if (bannerUrl == null && logoUrl != null)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: TvChapPalette.dark
                      ? const [Color(0xFF192A43), Color(0xFF263C5B)]
                      : const [Color(0xFFEAF2FC), Color(0xFFD6E6FA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Image.network(
                  logoUrl!,
                  width: 146,
                  height: 98,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const TvChapIcon(
                    TvChapIcons.liveTv,
                    color: _blue,
                    size: 54,
                  ),
                ),
              ),
            ),
          ),
        if (showSheen)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: sheenAnimation,
              builder: (context, _) {
                final t = Curves.easeInOutSine.transform(sheenAnimation.value);
                final sweep = -1.7 + (t * 3.4);
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(sweep - 0.55, -0.8),
                      end: Alignment(sweep + 0.55, 0.8),
                      colors: const [
                        Colors.transparent,
                        Color(0x16FFFFFF),
                        Color(0x38FFFFFF),
                        Color(0x16FFFFFF),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.36, 0.5, 0.64, 1.0],
                    ),
                  ),
                );
              },
            ),
          ),
        if (!isReflection) ...[
          // Dégradé cinématique bas pour lisibilité
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 88,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0x66081326),
                    Color(0xCC081326),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Badge chaîne verre dépoli en haut à gauche
          if (showChannelName)
            Positioned(
              top: 11,
              left: 12,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x660B182E),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TvChapIcon(
                          TvChapIcons.liveDot,
                          color: Color(0xFFFF5252),
                          size: 9,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Text(
                            channel.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (showChannelLogo && bannerUrl != null && logoUrl != null)
            Positioned(
              top: 12,
              left: 14,
              child: Transform.rotate(
                angle: -0.10,
                child: Container(
                  width: 62,
                  height: 42,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Image.network(
                    logoUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          if (description != null)
            Positioned(
              left: 14,
              right: showPlayButton ? 72 : 14,
              bottom: 12,
              child: Text(
                description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.28,
                  shadows: [
                    Shadow(
                      color: Color(0x66000000),
                      blurRadius: 6,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          if (showPlayButton && onPlay != null)
            Positioned(
              right: 11,
              bottom: 10,
              child: Material(
                color: _navy.withValues(alpha: 0.78),
                shape: const CircleBorder(
                  side: BorderSide(color: Colors.white, width: 2),
                ),
                child: IconButton(
                  tooltip: 'Regarder maintenant',
                  onPressed: onPlay,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 72,
                    height: 72,
                  ),
                  icon: const TvChapIcon(
                    TvChapIcons.playFilled,
                    color: Colors.white,
                    size: 30,
                  ),
                  iconSize: 44,
                ),
              ),
            ),
          // Bordure verre subtile
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(cardRadius),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.30),
                  width: 1.1,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
