import 'package:flutter/material.dart';

import '../core/constants/app_sizes.dart';

/// Efek shimmer halus yang dipakai untuk loading skeleton.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Color(0xFFEDF1F7),
              Color(0xFFF8FAFD),
              Color(0xFFEDF1F7),
            ],
            stops: const [0.1, 0.5, 0.9],
            transform: _SlidingGradientTransform(_controller.value),
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform(this.slidePercent);

  final double slidePercent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * (slidePercent * 2 - 1), 0, 0);
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFEDF1F7),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Skeleton generik untuk halaman yang sedang memuat data awal.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, this.padding = const EdgeInsets.all(AppSizes.pagePadding)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(width: 120, height: 12),
            const SizedBox(height: 12),
            const SkeletonBox(width: 220, height: 24, radius: 10),
            const SizedBox(height: AppSizes.xl),
            const SkeletonBox(height: 132, radius: AppSizes.radiusLg),
            const SizedBox(height: AppSizes.lg),
            Row(
              children: [
                for (var index = 0; index < 2; index++) ...[
                  if (index > 0) const SizedBox(width: AppSizes.md),
                  const Expanded(child: SkeletonBox(height: 104, radius: AppSizes.radiusLg)),
                ],
              ],
            ),
            const SizedBox(height: AppSizes.xl),
            const SkeletonBox(height: 210, radius: AppSizes.radiusLg),
          ],
        ),
      ),
    );
  }
}
