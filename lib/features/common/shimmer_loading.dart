import 'package:flutter/material.dart';

/// Lightweight, zero-dependency shimmer effect tuned for DeckLearn's
/// warm-cream light theme and charcoal dark theme.
class ShimmerScope extends StatefulWidget {
  const ShimmerScope({super.key, required this.child});

  final Widget child;

  @override
  State<ShimmerScope> createState() => _ShimmerScopeState();
}

class _ShimmerScopeState extends State<ShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? const Color(0xFF282630) : const Color(0xFFE7E1D5);
    final highlightColor =
        isDark ? const Color(0xFF3A3746) : const Color(0xFFF6F2EA);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = -1.0 + _controller.value * 3.0;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 1.0, -0.3),
              end: Alignment(slide, 0.3),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Basic rounded skeleton rectangle used inside [ShimmerScope].
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 14,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF282630) : const Color(0xFFE7E1D5),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Horizontal category tiles shimmer for HomeScreen's Categories carousel.
class HorizontalTilesShimmer extends StatelessWidget {
  const HorizontalTilesShimmer({super.key, this.height = 144});

  final double height;

  @override
  Widget build(BuildContext context) {
    return ShimmerScope(
      child: SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) => ShimmerBox(
            width: 128,
            height: height,
            borderRadius: 20,
          ),
        ),
      ),
    );
  }
}

/// Full-page card list shimmer for Course, Grammar Hub, Plan, and Games Hub.
class CardListShimmer extends StatelessWidget {
  const CardListShimmer({
    super.key,
    this.itemCount = 4,
    this.cardHeight = 124,
    this.showHeader = true,
  });

  final int itemCount;
  final double cardHeight;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return ShimmerScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
        children: [
          if (showHeader) ...[
            const ShimmerBox(height: 52, borderRadius: 22),
            const SizedBox(height: 16),
            const ShimmerBox(width: 210, height: 24, borderRadius: 10),
            const SizedBox(height: 8),
            const ShimmerBox(width: 150, height: 14, borderRadius: 8),
            const SizedBox(height: 16),
          ],
          for (var i = 0; i < itemCount; i++) ...[
            ShimmerBox(height: cardHeight, borderRadius: 24),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Detail screen shimmer for Topic Detail and Grammar Chapter screens.
class TopicDetailShimmer extends StatelessWidget {
  const TopicDetailShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: const [
          Row(
            children: [
              Expanded(child: ShimmerBox(height: 46, borderRadius: 24)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 46, borderRadius: 24)),
            ],
          ),
          SizedBox(height: 14),
          ShimmerBox(height: 52, borderRadius: 16),
          SizedBox(height: 18),
          ShimmerBox(width: 180, height: 20, borderRadius: 8),
          SizedBox(height: 12),
          ShimmerBox(height: 76, borderRadius: 18),
          SizedBox(height: 10),
          ShimmerBox(height: 76, borderRadius: 18),
          SizedBox(height: 10),
          ShimmerBox(height: 76, borderRadius: 18),
          SizedBox(height: 10),
          ShimmerBox(height: 76, borderRadius: 18),
        ],
      ),
    );
  }
}

/// Flashcard / study / shadowing shimmer skeleton.
class FlashcardShimmer extends StatelessWidget {
  const FlashcardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShimmerScope(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShimmerBox(height: 8, borderRadius: 6),
            SizedBox(height: 12),
            Center(child: ShimmerBox(width: 110, height: 16, borderRadius: 8)),
            SizedBox(height: 24),
            Expanded(child: ShimmerBox(height: 280, borderRadius: 28)),
            SizedBox(height: 20),
            ShimmerBox(height: 54, borderRadius: 28),
          ],
        ),
      ),
    );
  }
}

/// Quiz / mini-game shimmer skeleton (progress bar + prompt + option pills).
class QuizShimmer extends StatelessWidget {
  const QuizShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: const [
          ShimmerBox(height: 8, borderRadius: 6),
          SizedBox(height: 18),
          ShimmerBox(height: 140, borderRadius: 24),
          SizedBox(height: 20),
          ShimmerBox(height: 54, borderRadius: 28),
          SizedBox(height: 12),
          ShimmerBox(height: 54, borderRadius: 28),
          SizedBox(height: 12),
          ShimmerBox(height: 54, borderRadius: 28),
          SizedBox(height: 12),
          ShimmerBox(height: 54, borderRadius: 28),
        ],
      ),
    );
  }
}
