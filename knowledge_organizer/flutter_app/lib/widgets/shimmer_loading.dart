import 'package:flutter/material.dart';

class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerLoading({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 8,
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value + 1, 0),
              colors: const [
                Color(0xFF1A1F3A),
                Color(0xFF252B4A),
                Color(0xFF1A1F3A),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ArticleCardShimmer extends StatelessWidget {
  const ArticleCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F3A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ShimmerLoading(width: 32, height: 32, borderRadius: 16),
              const SizedBox(width: 12),
              const ShimmerLoading(width: 80, height: 14),
            ],
          ),
          const SizedBox(height: 16),
          const ShimmerLoading(height: 20),
          const SizedBox(height: 8),
          const ShimmerLoading(width: 200, height: 20),
          const SizedBox(height: 16),
          const ShimmerLoading(height: 14),
          const SizedBox(height: 6),
          const ShimmerLoading(width: 160, height: 14),
          const SizedBox(height: 16),
          Row(
            children: [
              const ShimmerLoading(width: 60, height: 22, borderRadius: 12),
              const SizedBox(width: 8),
              const ShimmerLoading(width: 60, height: 22, borderRadius: 12),
              const Spacer(),
              const ShimmerLoading(width: 80, height: 12),
            ],
          ),
        ],
      ),
    );
  }
}

class DetailShimmer extends StatelessWidget {
  const DetailShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerLoading(width: 100, height: 14),
          const SizedBox(height: 16),
          const ShimmerLoading(height: 28),
          const SizedBox(height: 12),
          const ShimmerLoading(width: 120, height: 14),
          const SizedBox(height: 32),
          for (int i = 0; i < 6; i++) ...[
            const ShimmerLoading(height: 14),
            const SizedBox(height: 8),
            const ShimmerLoading(width: 250, height: 14),
            const SizedBox(height: 8),
            const ShimmerLoading(height: 14),
            const SizedBox(height: 8),
            const ShimmerLoading(width: 180, height: 14),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }
}
