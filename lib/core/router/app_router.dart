import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// ── Screen imports ─────────────────────────────────────────────────────────
// Uncomment each import as you create the file:
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/signup_screen.dart';
import '../../features/home/screens/home_screen.dart';
// import '../../features/restaurant/screens/restaurant_details_screen.dart';
// import '../../features/restaurant/screens/food_details_screen.dart';
import '../../features/cart/screens/cart_screen.dart';
import '../../features/checkout/screens/checkout_screen.dart';
// import '../../features/tracking/screens/order_tracking_screen.dart';
// import '../../features/profile/screens/profile_screen.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/auth/providers/auth_provider.dart';

// ── Placeholder screens (delete each one as you build the real screen) ─────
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

// ── Route name constants ───────────────────────────────────────────────────
class AppRoutes {
  AppRoutes._();

  static const splash      = '/';
  static const onboarding  = '/onboarding';
  static const login       = '/login';
  static const signup      = '/signup';
  static const home        = '/home';
  static const restaurant  = '/restaurant/:restaurantId';
  static const food        = '/food/:foodId';
  static const cart        = '/cart';
  static const checkout    = '/checkout';
  static const tracking    = '/tracking';
  static const profile     = '/profile';

  // Helper: build restaurant path with an actual id
  static String restaurantPath(String id) => '/restaurant/$id';
  // Helper: build food path with an actual id
  static String foodPath(String id) => '/food/$id';
}



// ── Router provider ────────────────────────────────────────────────────────
final appRouterProvider = Provider<GoRouter>((ref) {
  // Listen to auth changes so the router refreshes on login/logout
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true, // set false before release

    // ── Redirect logic ─────────────────────────────────────────────────────
    redirect: (BuildContext context, GoRouterState state) {
      final isLoggedIn = authState.valueOrNull != null;
      final location   = state.matchedLocation;

      // Public routes — no auth needed
      const publicRoutes = [
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.signup,
      ];

      final isPublic = publicRoutes.contains(location);

      if (!isLoggedIn && !isPublic) {
        // Trying to access a protected page while logged out → go to login
        return AppRoutes.login;
      }

      if (isLoggedIn &&
          (location == AppRoutes.login || location == AppRoutes.signup)) {
        // Already logged in, no need to see auth screens → go home
        return AppRoutes.home;
      }

      return null; // no redirect needed
    },

    // ── Routes ─────────────────────────────────────────────────────────────
    routes: [

      // Splash
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (context, state) => _fadeTransition(
          state,
          const SplashScreen(),
        ),
      ),

      // Onboarding
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) => _slideTransition(
          state,
          const OnboardingScreen()
          // Replace with: OnboardingScreen()
        ),
      ),

      // Login
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) => _fadeTransition(
          state,
          const LoginScreen(),
          // Replace with: LoginScreen()
        ),
      ),

      // Sign Up
      GoRoute(
        path: AppRoutes.signup,
        name: 'signup',
        pageBuilder: (context, state) => _slideTransition(
          state,
          const SignUpScreen(),
          // Replace with: 
        ),
      ),

      // Home (main scaffold with bottom nav)
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => _fadeTransition(
          state,
          const HomeScreen(),
          // Replace with: HomeScreen()
        ),
        routes: [
          // Restaurant Details — nested so we can do /home/restaurant/:id
          GoRoute(
            path: 'restaurant/:restaurantId',
            name: 'restaurant',
            pageBuilder: (context, state) {
              final id = state.pathParameters['restaurantId']!;
              return _slideTransition(
                state,
                _Placeholder('Restaurant Details\nID: $id'),
                // Replace with: RestaurantDetailsScreen(restaurantId: id)
              );
            },
            routes: [
              // Food Details — nested under restaurant
              GoRoute(
                path: 'food/:foodId',
                name: 'food',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['foodId']!;
                  return _slideTransition(
                    state,
                    _Placeholder('Food Details\nID: $id'),
                    // Replace with: FoodDetailsScreen(foodId: id)
                  );
                },
              ),
            ],
          ),
        ],
      ),

      // Cart
      GoRoute(
        path: AppRoutes.cart,
        name: 'cart',
        pageBuilder: (context, state) => _slideTransition(
          state,
          const CartScreen(),
          // Replace with: CartScreen()
        ),
      ),

      // Checkout
      GoRoute(
        path: AppRoutes.checkout,
        name: 'checkout',
        pageBuilder: (context, state) => _slideTransition(
          state,
          const CheckoutScreen(),
          // Replace with: CheckoutScreen()
        ),
      ),

      // Order Tracking
      GoRoute(
        path: AppRoutes.tracking,
        name: 'tracking',
        pageBuilder: (context, state) => _slideTransition(
          state,
          const _Placeholder('Order Tracking'),
          // Replace with: OrderTrackingScreen()
        ),
      ),

      // Profile
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        pageBuilder: (context, state) => _slideTransition(
          state,
          const _Placeholder('Profile Screen'),
          // Replace with: ProfileScreen()
        ),
      ),
    ],

    // ── 404 error page ──────────────────────────────────────────────────────
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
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

// ── Transition helpers ─────────────────────────────────────────────────────
CustomTransitionPage<void> _fadeTransition(
  GoRouterState state,
  Widget child,
) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    );

CustomTransitionPage<void> _slideTransition(
  GoRouterState state,
  Widget child,
) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 250),
      transitionsBuilder: (_, animation, __, child) => SlideTransition(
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