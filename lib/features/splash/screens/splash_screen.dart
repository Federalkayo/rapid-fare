import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {

  // ── Animation controllers ──────────────────────────────────────────────────
  late final AnimationController _iconController;
  late final AnimationController _textController;
  late final AnimationController _loaderController;

  // ── Animations ─────────────────────────────────────────────────────────────
  late final Animation<double> _iconOpacity;
  late final Animation<Offset> _iconSlide;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _loaderOpacity;

  @override
  void initState() {
    super.initState();

    // Icon fades + slides up first
    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _iconOpacity = CurvedAnimation(
      parent: _iconController,
      curve: Curves.easeOut,
    );
    _iconSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _iconController,
      curve: Curves.easeOut,
    ));

    // Text fades in 150ms after icon
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _textOpacity = CurvedAnimation(
      parent: _textController,
      curve: Curves.easeOut,
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeOut,
    ));

    // Loader fades in 300ms after icon
    _loaderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _loaderOpacity = CurvedAnimation(
      parent: _loaderController,
      curve: Curves.easeIn,
    );

    // Sequence the animations
    _startAnimations();
  }

  Future<void> _startAnimations() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _iconController.forward();

    await Future.delayed(const Duration(milliseconds: 150));
    _textController.forward();

    await Future.delayed(const Duration(milliseconds: 300));
    _loaderController.forward();

    // Wait for the full splash duration, then navigate
    await Future.delayed(const Duration(milliseconds: 2200));
    _navigate();
  }

  void _navigate() {
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.go(AppRoutes.home);
    } else {
      context.go(AppRoutes.onboarding);
    }
  }

  @override
  void dispose() {
    _iconController.dispose();
    _textController.dispose();
    _loaderController.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ── Top spacer (1/4 of screen) ───────────────────────────────────
            const Spacer(flex: 2),

            // ── Icon ─────────────────────────────────────────────────────────
            Center(
              child: FadeTransition(
                opacity: _iconOpacity,
                child: SlideTransition(
                  position: _iconSlide,
                  child: _BrandMark(),
                ),
              ),
            ),

            const SizedBox(height: AppTheme.spaceLg),

            // ── Brand text ───────────────────────────────────────────────────
            Center(
              child: FadeTransition(
                opacity: _textOpacity,
                child: SlideTransition(
                  position: _textSlide,
                  child: _BrandText(),
                ),
              ),
            ),

            // ── Bottom spacer ────────────────────────────────────────────────
            const Spacer(flex: 3),

            // ── Loader + caption ─────────────────────────────────────────────
            Center(
              child: FadeTransition(
                opacity: _loaderOpacity,
                child: const _LoaderSection(),
              ),
            ),

            const SizedBox(height: AppTheme.spaceXl),
          ],
        ),
      ),
    );
  }
}

// ── Brand mark: icon tile with green dot ──────────────────────────────────────
class _BrandMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Main icon tile — rotated 3°, orange background
        Transform.rotate(
          angle: 0.052, // ~3 degrees in radians
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer, // Crave Orange
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26A04100),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Transform.rotate(
              angle: -0.052, // counter-rotate icon to keep it straight
              child: const Icon(
                Icons.delivery_dining,
                size: 48,
                color: AppTheme.onPrimary,
              ),
            ),
          ),
        ),

        // Green status dot — top-right corner
        Positioned(
          top: -8,
          right: -8,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.tertiary, // eco green
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.background,
                width: 3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Brand name + tagline ───────────────────────────────────────────────────────
class _BrandText extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // "Rapid Fare"
        Text(
          'Rapid Fare',
          style: AppTheme.headlineLgMobile.copyWith(
            color: AppTheme.onSurface,
            letterSpacing: -0.3,
          ),
        ),

        const SizedBox(height: AppTheme.spaceXs),

        // "FRESHNESS DELIVERED FAST"
        Text(
          'FRESHNESS DELIVERED FAST',
          style: AppTheme.labelSm.copyWith(
            color: AppTheme.secondary,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}

// ── Linear progress loader + caption ──────────────────────────────────────────
class _LoaderSection extends StatelessWidget {
  const _LoaderSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Material 3-style linear loader
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            width: 120,
            height: 4,
            child: LinearProgressIndicator(
              backgroundColor: AppTheme.secondaryContainer,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppTheme.primary,
              ),
            ),
          ),
        ),

        const SizedBox(height: AppTheme.spaceSm),

        // Caption
        Text(
          'Loading your appetite...',
          style: AppTheme.labelSm.copyWith(
            color: AppTheme.onSecondaryContainer,
          ),
        ),
      ],
    );
  }
}