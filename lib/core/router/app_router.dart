import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/providers/auth_provider.dart';

// ── Screen imports — uncomment as you build each screen ───────────────────────
import '../../features/splash/screens/splash_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/signup_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/restaurant/screens/restaurant_details_screen.dart';
// import '../../features/restaurant/screens/food_details_screen.dart';
import '../../features/cart/screens/cart_screen.dart';
import '../../features/checkout/screens/checkout_screen.dart';
// import '../../features/tracking/screens/order_tracking_screen.dart';
// import '../../features/profile/screens/profile_screen.dart';

// Placeholder for screens not built yet
class _Placeholder extends StatelessWidget {
  final String name;
  const _Placeholder(this.name);
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name)),
        body: Center(
          child: Text('$name\n(coming soon)',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18)),
        ),
      );
}

// ── Route name constants ───────────────────────────────────────────────────────
class AppRoutes {
  AppRoutes._();

  // ── All routes are TOP-LEVEL (not nested) ──────────────────────────────────
  // This is the FIX — nested routes under /home caused /restaurant/r1 to 404
  static const splash     = '/';
  static const onboarding = '/onboarding';
  static const login      = '/login';
  static const signup     = '/signup';
  static const home       = '/home';
  static const restaurant = '/restaurant/:restaurantId';
  static const food       = '/food/:foodId';
  static const cart       = '/cart';
  static const checkout   = '/checkout';
  static const tracking   = '/tracking';
  static const profile    = '/profile';

  // Path builders — use these when navigating
  static String restaurantPath(String id) => '/restaurant/$id';
  static String foodPath(String id)       => '/food/$id';
}

// ── Router provider ────────────────────────────────────────────────────────────
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,

    // ── Auth redirect guard ──────────────────────────────────────────────────
    redirect: (BuildContext context, GoRouterState state) {
      final isLoggedIn = authState.valueOrNull != null;
      final location   = state.matchedLocation;

      const publicRoutes = [
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.signup,
      ];

      final isPublic = publicRoutes.contains(location);

      if (!isLoggedIn && !isPublic) return AppRoutes.login;
      if (isLoggedIn &&
          (location == AppRoutes.login ||
           location == AppRoutes.signup)) {
        return AppRoutes.home;
      }
      return null;
    },

    routes: [
      // ── Public routes ──────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (context, state) =>
            _fade(state, const SplashScreen()),
      ),

      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) =>
            _slide(state, const OnboardingScreen()),
      ),

      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) =>
            _fade(state, const LoginScreen()),
      ),

      GoRoute(
        path: AppRoutes.signup,
        name: 'signup',
        pageBuilder: (context, state) =>
            _slide(state, const SignUpScreen()),
      ),

      // ── App routes — all top-level, NOT nested under /home ─────────────────
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) =>
            _fade(state, const HomeScreen()),
      ),

      // /restaurant/:restaurantId  — top level, always reachable
      GoRoute(
        path: AppRoutes.restaurant,
        name: 'restaurant',
        pageBuilder: (context, state) {
          final id = state.pathParameters['restaurantId']!;
          return _slide(
            state,
            RestaurantDetailsScreen(restaurantId: id),
          );
        },
      ),

      // /food/:foodId  — top level
      GoRoute(
        path: AppRoutes.food,
        name: 'food',
        pageBuilder: (context, state) {
          final id = state.pathParameters['foodId']!;
          return _slide(
            state,
            _Placeholder('Food Details\nID: $id'),
            // Replace with: FoodDetailsScreen(foodId: id)
          );
        },
      ),

      GoRoute(
        path: AppRoutes.cart,
        name: 'cart',
        pageBuilder: (context, state) =>
            _slide(state, const CartScreen()),
      ),

      GoRoute(
        path: AppRoutes.checkout,
        name: 'checkout',
        pageBuilder: (context, state) =>
            _slide(state, const CheckoutScreen()),
      ),

      GoRoute(
        path: AppRoutes.tracking,
        name: 'tracking',
        pageBuilder: (context, state) =>
            _slide(state, const _Placeholder('Order Tracking')),
            // Replace with: OrderTrackingScreen()
      ),

      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        pageBuilder: (context, state) =>
            _slide(state, const _Placeholder('Profile Screen')),
            // Replace with: ProfileScreen()
      ),
    ],

    // ── 404 ───────────────────────────────────────────────────────────────────
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Page not found: ${state.uri}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  );
});

// ── Transition helpers ─────────────────────────────────────────────────────────
CustomTransitionPage<void> _fade(
        GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    );

CustomTransitionPage<void> _slide(
        GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 250),
      transitionsBuilder: (_, animation, __, child) =>
          SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            )),
            child: child,
          ),
    );