import 'package:flutter/material.dart';

import 'tvchap_palette.dart';

/// TVChap's lightweight shimmer placeholder for screens waiting on API data.
class TvChapSkeleton extends StatefulWidget {
  const TvChapSkeleton({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
  });

  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;

  @override
  State<TvChapSkeleton> createState() => _TvChapSkeletonState();
}

class _TvChapSkeletonState extends State<TvChapSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  )..repeat();

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _animation,
    child: widget.child,
    builder: (context, child) => ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) {
        final shift = bounds.width * (_animation.value * 2.2 - 1.1);
        return LinearGradient(
          colors: [
            widget.baseColor ?? TvChapPalette.surfaceRaised,
            widget.highlightColor ?? TvChapPalette.surface,
            widget.baseColor ?? TvChapPalette.surfaceRaised,
          ],
          stops: const [0.34, 0.5, 0.66],
        ).createShader(bounds.shift(Offset(shift, 0)));
      },
      child: child,
    ),
  );
}

class TvChapSkeletonBlock extends StatelessWidget {
  const TvChapSkeletonBlock({
    super.key,
    this.width,
    required this.height,
    this.radius = 10,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: TvChapPalette.surfaceRaised,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class CatalogHomeSkeleton extends StatelessWidget {
  const CatalogHomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const TvChapSkeleton(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TvChapSkeletonBlock(height: 190, radius: 12),
        SizedBox(height: 24),
        _SkeletonSectionHeading(),
        SizedBox(height: 11),
        _SkeletonLogoRail(),
        SizedBox(height: 24),
        _SkeletonSectionHeading(),
        SizedBox(height: 11),
        _SkeletonProgramRail(),
        SizedBox(height: 24),
        _SkeletonSectionHeading(),
        SizedBox(height: 11),
        _SkeletonLogoRail(),
      ],
    ),
  );
}

class ChannelListSkeleton extends StatelessWidget {
  const ChannelListSkeleton({super.key, this.count = 7});

  final int count;

  @override
  Widget build(BuildContext context) => TvChapSkeleton(
    child: Column(
      children: List.generate(
        count,
        (index) => const Padding(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            children: [
              TvChapSkeletonBlock(width: 58, height: 48, radius: 8),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TvChapSkeletonBlock(width: 112, height: 13, radius: 5),
                    SizedBox(height: 8),
                    TvChapSkeletonBlock(width: 170, height: 10, radius: 5),
                  ],
                ),
              ),
              SizedBox(width: 8),
              TvChapSkeletonBlock(width: 50, height: 25, radius: 8),
              SizedBox(width: 10),
              TvChapSkeletonBlock(width: 36, height: 36, radius: 18),
            ],
          ),
        ),
      ),
    ),
  );
}

class RecommendationSkeleton extends StatelessWidget {
  const RecommendationSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const TvChapSkeleton(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SkeletonSectionHeading(),
        SizedBox(height: 12),
        TvChapSkeletonBlock(height: 205, radius: 12),
        SizedBox(height: 23),
        _SkeletonSectionHeading(),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: TvChapSkeletonBlock(height: 96, radius: 10)),
            SizedBox(width: 10),
            Expanded(child: TvChapSkeletonBlock(height: 96, radius: 10)),
            SizedBox(width: 10),
            Expanded(child: TvChapSkeletonBlock(height: 96, radius: 10)),
          ],
        ),
        SizedBox(height: 23),
        _SkeletonSectionHeading(),
        SizedBox(height: 12),
        _SkeletonLogoRail(),
      ],
    ),
  );
}

class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const TvChapSkeleton(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TvChapSkeletonBlock(height: 90, radius: 16),
        SizedBox(height: 12),
        TvChapSkeletonBlock(height: 74, radius: 14),
        SizedBox(height: 22),
        TvChapSkeletonBlock(width: 110, height: 14, radius: 5),
        SizedBox(height: 10),
        TvChapSkeletonBlock(height: 360, radius: 12),
      ],
    ),
  );
}

class _SkeletonSectionHeading extends StatelessWidget {
  const _SkeletonSectionHeading();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      TvChapSkeletonBlock(width: 142, height: 15, radius: 5),
      TvChapSkeletonBlock(width: 54, height: 12, radius: 5),
    ],
  );
}

class _SkeletonLogoRail extends StatelessWidget {
  const _SkeletonLogoRail();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(child: TvChapSkeletonBlock(height: 78, radius: 10)),
      SizedBox(width: 9),
      Expanded(child: TvChapSkeletonBlock(height: 78, radius: 10)),
      SizedBox(width: 9),
      Expanded(child: TvChapSkeletonBlock(height: 78, radius: 10)),
      SizedBox(width: 9),
      Expanded(child: TvChapSkeletonBlock(height: 78, radius: 10)),
    ],
  );
}

class _SkeletonProgramRail extends StatelessWidget {
  const _SkeletonProgramRail();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(child: TvChapSkeletonBlock(height: 170, radius: 10)),
      SizedBox(width: 10),
      Expanded(child: TvChapSkeletonBlock(height: 170, radius: 10)),
      SizedBox(width: 10),
      Expanded(child: TvChapSkeletonBlock(height: 170, radius: 10)),
    ],
  );
}
