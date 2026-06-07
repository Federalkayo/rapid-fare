import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';

// ── Slide data model ───────────────────────────────────────────────────────────
class _OnboardingSlide {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _OnboardingSlide({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });
}

const _slides = [
  _OnboardingSlide(
    icon: Icons.restaurant_menu_rounded,
    iconBg: Color(0xFFFFF3EB),
    iconColor: AppTheme.primaryContainer,
    title: 'Delicious Meals\nDelivered',
    subtitle:
        'Get your favorite food from local restaurants delivered fast to your doorstep.',
  ),
  _OnboardingSlide(
    icon: Icons.location_on_rounded,
    iconBg: Color(0xFFE8F5E9),
    iconColor: AppTheme.tertiary,
    title: 'Real-Time\nOrder Tracking',
    subtitle:
        'Follow your order every step of the way — from the kitchen to your door.',
  ),
  _OnboardingSlide(
    icon: Icons.flash_on_rounded,
    iconBg: Color(0xFFFFF8E1),
    iconColor: Color(0xFFF9A825),
    title: 'Fast & Reliable\nDelivery',
    subtitle:
        'Most orders arrive in under 30 minutes. Freshness and speed, guaranteed.',
  ),
];

// ── Screen ─────────────────────────────────────────────────────────────────────
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {

  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Per-slide animation controller
  late List<AnimationController> _slideControllers;
  late List<Animation<double>> _slideOpacities;
  late List<Animation<Offset>> _slideOffsets;

  @override
  void initState() {
    super.initState();

    _slideControllers = List.generate(
      _slides.length,
      (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 500),
      ),
    );

    _slideOpacities = _slideControllers
        .map((c) => CurvedAnimation(parent: c, curve: Curves.easeOut))
        .toList();

    _slideOffsets = _slideControllers
        .map((c) => Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: c, curve: Curves.easeOut)))
        .toList();

    // Animate first slide in immediately
    _slideControllers[0].forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in _slideControllers) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Navigation helpers ─────────────────────────────────────────────────────
  void _goToPage(int index) {
    _slideControllers[index].reset();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _slideControllers[index].forward();
  }

  void _onContinue() {
    if (_currentPage < _slides.length - 1) {
      _goToPage(_currentPage + 1);
    } else {
      context.go(AppRoutes.login);
    }
  }

  void _onSkip() => context.go(AppRoutes.login);

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Ambient background blobs
          _AmbientBlobs(),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ── Top brand wordmark ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppTheme.spaceXl,
                    left: AppTheme.marginMobile,
                    right: AppTheme.marginMobile,
                  ),
                  child: Center(
                    child: Text(
                      'Crave',
                      style: AppTheme.headlineLgMobile.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                // ── PageView ───────────────────────────────────────────────
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    itemCount: _slides.length,
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return FadeTransition(
                        opacity: _slideOpacities[index],
                        child: SlideTransition(
                          position: _slideOffsets[index],
                          child: _SlideContent(slide: slide),
                        ),
                      );
                    },
                  ),
                ),

                // ── Footer: dots + buttons ─────────────────────────────────
                _Footer(
                  currentPage: _currentPage,
                  total: _slides.length,
                  onSkip: _onSkip,
                  onContinue: _onContinue,
                  isLastPage: _currentPage == _slides.length - 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Single slide content ───────────────────────────────────────────────────────
class _SlideContent extends StatelessWidget {
  final _OnboardingSlide slide;
  const _SlideContent({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.marginMobile),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration container
          _IllustrationBox(slide: slide),

          const SizedBox(height: AppTheme.spaceXl),

          // Title
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: AppTheme.headlineLgMobile.copyWith(
              color: AppTheme.onSurface,
              letterSpacing: -0.3,
              height: 1.2,
            ),
          ),

          const SizedBox(height: AppTheme.spaceMd),

          // Subtitle
          Text(
            slide.subtitle,
            textAlign: TextAlign.center,
            style: AppTheme.bodyLg.copyWith(
              color: AppTheme.secondary,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Illustration box ───────────────────────────────────────────────────────────
class _IllustrationBox extends StatelessWidget {
  final _OnboardingSlide slide;
  const _IllustrationBox({required this.slide});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size.width * 0.62;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft ambient glow behind icon
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: slide.iconBg,
            ),
          ),

          // Pulsing ring
          _PulsingRing(color: slide.iconColor),

          // Icon tile — slightly rotated like splash
          Transform.rotate(
            angle: 0.04,
            child: Container(
              width: size * 0.46,
              height: size * 0.46,
              decoration: BoxDecoration(
                color: slide.iconBg,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(
                  color: slide.iconColor.withAlpha(40),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: slide.iconColor.withAlpha(40),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Transform.rotate(
                angle: -0.04,
                child: Icon(
                  slide.icon,
                  size: size * 0.22,
                  color: slide.iconColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pulsing ring animation ─────────────────────────────────────────────────────
class _PulsingRing extends StatefulWidget {
  final Color color;
  const _PulsingRing({required this.color});

  @override
  State<_PulsingRing> createState() => _PulsingRingState();
}

class _PulsingRingState extends State<_PulsingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _scale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _opacity = Tween<double>(begin: 0.18, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size.width * 0.62;
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => Transform.scale(
        scale: _scale.value,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.color.withAlpha(
                (_opacity.value * 255).round(),
              ),
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Footer: dots + skip + continue ────────────────────────────────────────────
class _Footer extends StatelessWidget {
  final int currentPage;
  final int total;
  final VoidCallback onSkip;
  final VoidCallback onContinue;
  final bool isLastPage;

  const _Footer({
    required this.currentPage,
    required this.total,
    required this.onSkip,
    required this.onContinue,
    required this.isLastPage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppTheme.marginMobile,
        AppTheme.spaceLg,
        AppTheme.marginMobile,
        AppTheme.spaceLg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppTheme.background.withAlpha(230),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Page indicator dots
          _DotIndicators(currentPage: currentPage, total: total),

          const SizedBox(height: AppTheme.spaceLg),

          // Skip / Continue row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Skip button — hidden on last page
              AnimatedOpacity(
                opacity: isLastPage ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: TextButton(
                  onPressed: isLastPage ? null : onSkip,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.secondary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceMd,
                      vertical: AppTheme.spaceSm,
                    ),
                  ),
                  child: Text(
                    'Skip',
                    style: AppTheme.labelLg.copyWith(color: AppTheme.secondary),
                  ),
                ),
              ),

              // Continue / Get Started button
              _ContinueButton(
                isLastPage: isLastPage,
                onPressed: onContinue,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Animated dot indicators ────────────────────────────────────────────────────
class _DotIndicators extends StatelessWidget {
  final int currentPage;
  final int total;
  const _DotIndicators({required this.currentPage, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (index) {
        final isActive = index == currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 32 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            color: isActive
                ? AppTheme.primaryContainer  // wide orange dot = active
                : AppTheme.secondaryContainer, // small gray dot = inactive
          ),
        );
      }),
    );
  }
}

// ── Continue / Get Started button ─────────────────────────────────────────────
class _ContinueButton extends StatefulWidget {
  final bool isLastPage;
  final VoidCallback onPressed;
  const _ContinueButton({required this.isLastPage, required this.onPressed});

  @override
  State<_ContinueButton> createState() => _ContinueButtonState();
}

class _ContinueButtonState extends State<_ContinueButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 150),
      lowerBound: 0.95,
      upperBound: 1.0,
      value: 1.0,
    );
    _scaleAnim = _pressController;
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: GestureDetector(
        onTapDown: (_) => _pressController.reverse(),
        onTapUp: (_) {
          _pressController.forward();
          widget.onPressed();
        },
        onTapCancel: () => _pressController.forward(),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceXl,
            vertical: AppTheme.spaceMd,
          ),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33FF6B00),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.isLastPage ? 'Get Started' : 'Continue',
                style: AppTheme.labelLg.copyWith(color: AppTheme.onPrimary),
              ),
              const SizedBox(width: AppTheme.spaceSm),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: AppTheme.onPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Ambient background blobs ───────────────────────────────────────────────────
class _AmbientBlobs extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          // Top-left warm blob
          Positioned(
            top: -60,
            left: -60,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primary.withAlpha(13), // 5% opacity
              ),
            ),
          ),
          // Bottom-right cool blob
          Positioned(
            bottom: 40,
            right: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.tertiary.withAlpha(13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}