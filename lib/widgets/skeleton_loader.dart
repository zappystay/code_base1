import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Animated shimmer effect for skeleton loaders
class _ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const _ShimmerBox({
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _animation = Tween<double>(
      begin: -2,
      end: 2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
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
                Color(0xFF1A1A1A),
                Color(0xFF2A2A2A),
                Color(0xFF222222),
                Color(0xFF1A1A1A),
              ],
              stops: const [0.0, 0.35, 0.65, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// Hotel card skeleton for Explore Hotels screen
class HotelCardSkeleton extends StatelessWidget {
  const HotelCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image placeholder
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: _ShimmerBox(
              width: double.infinity,
              height: 200,
              borderRadius: 0,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(width: 200, height: 18, borderRadius: 6),
                const SizedBox(height: 8),
                _ShimmerBox(width: 140, height: 13, borderRadius: 5),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ShimmerBox(width: 60, height: 24, borderRadius: 12),
                    const SizedBox(width: 8),
                    _ShimmerBox(width: 80, height: 24, borderRadius: 12),
                    const Spacer(),
                    _ShimmerBox(width: 70, height: 18, borderRadius: 6),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// List of hotel card skeletons
class HotelListSkeleton extends StatelessWidget {
  final int count;
  const HotelListSkeleton({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      itemBuilder: (_, __) => const HotelCardSkeleton(),
    );
  }
}

/// Order card skeleton
class OrderCardSkeleton extends StatelessWidget {
  const OrderCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ShimmerBox(width: 44, height: 44, borderRadius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ShimmerBox(width: 160, height: 15, borderRadius: 5),
                    const SizedBox(height: 6),
                    _ShimmerBox(width: 100, height: 12, borderRadius: 4),
                  ],
                ),
              ),
              _ShimmerBox(width: 70, height: 26, borderRadius: 13),
            ],
          ),
          const SizedBox(height: 12),
          _ShimmerBox(width: double.infinity, height: 1, borderRadius: 0),
          const SizedBox(height: 12),
          Row(
            children: [
              _ShimmerBox(width: 80, height: 12, borderRadius: 4),
              const Spacer(),
              _ShimmerBox(width: 60, height: 16, borderRadius: 5),
            ],
          ),
        ],
      ),
    );
  }
}

/// Invoice card skeleton
class InvoiceCardSkeleton extends StatelessWidget {
  const InvoiceCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ShimmerBox(width: 180, height: 16, borderRadius: 5),
                    const SizedBox(height: 6),
                    _ShimmerBox(width: 120, height: 12, borderRadius: 4),
                  ],
                ),
              ),
              _ShimmerBox(width: 80, height: 28, borderRadius: 8),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _ShimmerBox(width: 100, height: 12, borderRadius: 4),
              const SizedBox(width: 16),
              _ShimmerBox(width: 100, height: 12, borderRadius: 4),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ShimmerBox(width: 70, height: 22, borderRadius: 11),
              const Spacer(),
              _ShimmerBox(width: 90, height: 14, borderRadius: 5),
            ],
          ),
        ],
      ),
    );
  }
}

/// Stay card skeleton
class StayCardSkeleton extends StatelessWidget {
  const StayCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: _ShimmerBox(
              width: double.infinity,
              height: 160,
              borderRadius: 0,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(width: 200, height: 18, borderRadius: 6),
                const SizedBox(height: 8),
                _ShimmerBox(width: 140, height: 13, borderRadius: 5),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ShimmerBox(width: 110, height: 36, borderRadius: 10),
                    const SizedBox(width: 12),
                    _ShimmerBox(width: 110, height: 36, borderRadius: 10),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Service item skeleton (for room keeping, laundry, kitchen)
class ServiceItemSkeleton extends StatelessWidget {
  const ServiceItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Row(
        children: [
          _ShimmerBox(width: 64, height: 64, borderRadius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(width: 140, height: 15, borderRadius: 5),
                const SizedBox(height: 6),
                _ShimmerBox(width: 90, height: 12, borderRadius: 4),
                const SizedBox(height: 8),
                _ShimmerBox(width: 60, height: 16, borderRadius: 5),
              ],
            ),
          ),
          _ShimmerBox(width: 80, height: 32, borderRadius: 10),
        ],
      ),
    );
  }
}

/// Sassy Zappy Stay loading screen with premium icon animation
class ZappyLoadingScreen extends StatefulWidget {
  final String? message;
  const ZappyLoadingScreen({super.key, this.message});

  @override
  State<ZappyLoadingScreen> createState() => _ZappyLoadingScreenState();
}

class _ZappyLoadingScreenState extends State<ZappyLoadingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _glowController;
  late Animation<double> _pulseAnim;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _glowAnim = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Outer glow ring
          AnimatedBuilder(
            animation: Listenable.merge([_pulseAnim, _glowAnim]),
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnim.value,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(
                          0xFF47C5FB,
                        ).withValues(alpha: _glowAnim.value * 0.4),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                      BoxShadow(
                        color: AppTheme.primaryDark.withValues(
                          alpha: _glowAnim.value * 0.25,
                        ),
                        blurRadius: 60,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF1A1A2E),
                          AppTheme.backgroundDark,
                        ],
                      ),
                      border: Border.all(
                        color: const Color(
                          0xFF47C5FB,
                        ).withValues(alpha: _glowAnim.value * 0.6),
                        width: 1.5,
                      ),
                    ),
                    padding: const EdgeInsets.all(24),
                    child: SvgPicture.asset(
                      'assets/images/img_app_logo.svg',
                      width: 60,
                      height: 60,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 32),
          // Spinning dots indicator
          AnimatedBuilder(
            animation: _rotateController,
            builder: (context, child) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final delay = i / 3;
                  final value = ((_rotateController.value - delay) % 1.0);
                  final opacity = value < 0.5 ? value * 2 : (1.0 - value) * 2;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(
                        0xFF47C5FB,
                      ).withValues(alpha: opacity.clamp(0.2, 1.0)),
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            widget.message ?? 'Loading...',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textMediumEmphasisDark,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Zappy Stay',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF47C5FB).withValues(alpha: 0.7),
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-page Zappy loading overlay (for initial screen loads)
class ZappyLoadingPage extends StatelessWidget {
  final String? message;
  const ZappyLoadingPage({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: ZappyLoadingScreen(message: message),
    );
  }
}
