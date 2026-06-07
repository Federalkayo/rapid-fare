import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rapid_fare/features/cart/models/cart_item_model.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../restaurant/models/restaurant_model.dart';
import '../../restaurant/models/food_model.dart';
import '../providers/restaurants_provider.dart';

// ── Category data ──────────────────────────────────────────────────────────────
class _Category {
  final String label;
  final IconData icon;
  const _Category(this.label, this.icon);
}

const _categories = [
  _Category('Pizza',   Icons.local_pizza_rounded),
  _Category('Burger',  Icons.lunch_dining_rounded),
  _Category('Sushi',   Icons.set_meal_rounded),
  _Category('Dessert', Icons.icecream_rounded),
  _Category('Ramen',   Icons.ramen_dining_rounded),
];

// ── Screen ─────────────────────────────────────────────────────────────────────
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _navIndex = 0;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    setState(() => _navIndex = index);
    switch (index) {
      case 1: context.push(AppRoutes.tracking);  break;
      case 2: context.push(AppRoutes.cart);      break;
      case 3: context.push(AppRoutes.profile);   break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartItemCountProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // ── Sticky header ──────────────────────────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyHeaderDelegate(
                child: _HomeHeader(
                  searchController: _searchController,
                  onSearch: (q) =>
                      ref.read(searchQueryProvider.notifier).state = q,
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppTheme.spaceMd),

                  // ── Location row ─────────────────────────────────────────
                  const _LocationRow(),

                  const SizedBox(height: AppTheme.spaceMd),

                  // ── Category chips ───────────────────────────────────────
                  _CategoryChips(),

                  const SizedBox(height: AppTheme.spaceLg),

                  // ── Popular restaurants ──────────────────────────────────
                  _SectionHeader(
                    title: 'Popular Restaurants',
                    actionLabel: 'View all',
                    onAction: () {},
                  ),

                  const SizedBox(height: AppTheme.spaceMd),

                  // Featured large card
                  _FeaturedRestaurantCard(),

                  const SizedBox(height: AppTheme.spaceMd),

                  // Grid of smaller cards
                  _RestaurantGrid(),

                  const SizedBox(height: AppTheme.spaceLg),

                  // ── Recommended meals ─────────────────────────────────────
                  _SectionHeader(
                    title: 'Recommended Meals',
                    actionLabel: 'See all',
                    onAction: () {},
                  ),

                  const SizedBox(height: AppTheme.spaceMd),

                  _RecommendedMealsList(),

                  // Bottom padding for nav bar
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ],
        ),
      ),

      // ── Bottom navigation bar ──────────────────────────────────────────────
      bottomNavigationBar: _BottomNavBar(
        currentIndex: _navIndex,
        cartCount: cartCount,
        onTap: _onNavTap,
      ),
    );
  }
}

// ── Sticky header delegate ─────────────────────────────────────────────────────
class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  const _StickyHeaderDelegate({required this.child});

  @override
  double get minExtent => 140;
  @override
  double get maxExtent => 140;

  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      Material(color: AppTheme.background, child: child);

  @override
  bool shouldRebuild(_StickyHeaderDelegate old) => old.child != child;
}

// ── Home header: avatar + greeting + notification + search ────────────────────
class _HomeHeader extends ConsumerWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;

  const _HomeHeader({
    required this.searchController,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName = ref.watch(userFirstNameProvider);
    final profile   = ref.watch(userProfileProvider).valueOrNull;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.marginMobile, AppTheme.spaceMd,
        AppTheme.marginMobile, AppTheme.spaceSm,
      ),
      child: Column(
        children: [
          // Row 1: avatar + greeting + bell
          Row(
            children: [
              // Avatar
              _Avatar(initials: profile?.initials ?? '?'),
              const SizedBox(width: AppTheme.spaceMd),

              // Greeting
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: AppTheme.labelSm.copyWith(
                          color: AppTheme.onSurfaceVariant),
                    ),
                    Text(
                      firstName,
                      style: AppTheme.headlineLgMobile.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Notification bell
              _NotificationBell(),
            ],
          ),

          const SizedBox(height: AppTheme.spaceMd),

          // Row 2: search bar + filter button
          _SearchBar(
            controller: searchController,
            onChanged: onSearch,
          ),
        ],
      ),
    );
  }
}

// ── Avatar circle ──────────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  final String initials;
  const _Avatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.secondaryContainer,
      ),
      child: Center(
        child: Text(
          initials,
          style: AppTheme.labelLg.copyWith(
            color: AppTheme.onSecondaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ── Notification bell ──────────────────────────────────────────────────────────
class _NotificationBell extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.surfaceContainer,
          ),
          child: const Icon(
            Icons.notifications_outlined,
            color: AppTheme.primary,
            size: 22,
          ),
        ),
        // Red dot
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.error,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Search bar ─────────────────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Input pill
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainer,
              borderRadius:
                  BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Row(
              children: [
                const SizedBox(width: AppTheme.spaceMd),
                const Icon(Icons.search_rounded,
                    color: AppTheme.secondary, size: 22),
                const SizedBox(width: AppTheme.spaceSm),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    style: AppTheme.bodyMd
                        .copyWith(color: AppTheme.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Search restaurants or meals...',
                      hintStyle: AppTheme.bodyMd
                          .copyWith(color: AppTheme.secondary),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      fillColor: Colors.transparent,
                      filled: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: AppTheme.spaceSm),

        // Filter button
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            boxShadow: AppTheme.buttonShadow,
          ),
          child: const Icon(
            Icons.tune_rounded,
            color: AppTheme.onPrimary,
            size: 22,
          ),
        ),
      ],
    );
  }
}

// ── Location row ───────────────────────────────────────────────────────────────
class _LocationRow extends StatelessWidget {
  const _LocationRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.marginMobile),
      child: Row(
        children: [
          const Icon(Icons.location_on_rounded,
              color: AppTheme.primary, size: 18),
          const SizedBox(width: 4),
          Text(
            'Downtown, Central Park',
            style: AppTheme.titleMd.copyWith(
              color: AppTheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 2),
          const Icon(Icons.expand_more_rounded,
              color: AppTheme.primary, size: 20),
        ],
      ),
    );
  }
}

// ── Category chips ─────────────────────────────────────────────────────────────
class _CategoryChips extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider);

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.marginMobile),
        itemCount: _categories.length,
        separatorBuilder: (_, __) =>
            const SizedBox(width: AppTheme.gutterMobile),
        itemBuilder: (context, i) {
          final cat = _categories[i];
          final isActive = selected == cat.label;
          return _CategoryChip(
            label: cat.label,
            icon: cat.icon,
            isActive: isActive,
            onTap: () {
              ref.read(selectedCategoryProvider.notifier).state =
                  isActive ? '' : cat.label;
            },
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd,
          vertical: AppTheme.spaceXs + 2,
        ),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.primaryContainer
              : AppTheme.surfaceContainer,
          borderRadius:
              BorderRadius.circular(AppTheme.radiusFull),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive
                  ? AppTheme.onPrimary
                  : AppTheme.secondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTheme.labelLg.copyWith(
                color: isActive
                    ? AppTheme.onPrimary
                    : AppTheme.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Section header ─────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.marginMobile),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: AppTheme.headlineLgMobile
                  .copyWith(color: AppTheme.onSurface)),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
                foregroundColor: AppTheme.primary,
                padding: EdgeInsets.zero),
            child: Text(actionLabel,
                style: AppTheme.labelLg
                    .copyWith(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }
}

// ── Featured restaurant card (large) ──────────────────────────────────────────
class _FeaturedRestaurantCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featured = ref.watch(featuredRestaurantProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.marginMobile),
      child: featured.when(
        loading: () => _RestaurantCardSkeleton(height: 220),
        error: (_, __) => const SizedBox.shrink(),
        data: (restaurant) {
          if (restaurant == null) return const SizedBox.shrink();
          return _LargeRestaurantCard(restaurant: restaurant);
        },
      ),
    );
  }
}

class _LargeRestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  const _LargeRestaurantCard({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(
          AppRoutes.restaurantPath(restaurant.id)),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius:
              BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Stack(
              children: [
                _RestaurantImage(
                    imageUrl: restaurant.imageUrl, height: 192),
                // Rating badge
                Positioned(
                  top: 12,
                  right: 12,
                  child: _RatingBadge(rating: restaurant.rating),
                ),
              ],
            ),
            // Info row
            Padding(
              padding: const EdgeInsets.all(AppTheme.spaceMd),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          restaurant.name,
                          style: AppTheme.titleLg.copyWith(
                              color: AppTheme.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.timer_outlined,
                                size: 14,
                                color:
                                    AppTheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              '${restaurant.deliveryTime} • ${restaurant.priceRange} • ${restaurant.category}',
                              style: AppTheme.bodyMd.copyWith(
                                  color: AppTheme
                                      .onSurfaceVariant),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (restaurant.freeDelivery)
                    _FreeDeliveryBadge(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Restaurant grid (smaller cards) ───────────────────────────────────────────
class _RestaurantGrid extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gridAsync = ref.watch(gridRestaurantsProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.marginMobile),
      child: gridAsync.when(
        loading: () => Row(children: [
          Expanded(child: _RestaurantCardSkeleton(height: 160)),
          const SizedBox(width: AppTheme.gutterMobile),
          Expanded(child: _RestaurantCardSkeleton(height: 160)),
        ]),
        error: (_, __) => const SizedBox.shrink(),
        data: (restaurants) {
          if (restaurants.isEmpty) return const SizedBox.shrink();
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppTheme.gutterMobile,
              mainAxisSpacing: AppTheme.gutterMobile,
              childAspectRatio: 0.85,
            ),
            itemCount: restaurants.length,
            itemBuilder: (_, i) =>
                _SmallRestaurantCard(restaurant: restaurants[i]),
          );
        },
      ),
    );
  }
}

class _SmallRestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  const _SmallRestaurantCard({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(
          AppRoutes.restaurantPath(restaurant.id)),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius:
              BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                _RestaurantImage(
                    imageUrl: restaurant.imageUrl, height: 120),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _RatingBadge(
                      rating: restaurant.rating, small: true),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppTheme.spaceSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    style: AppTheme.titleMd
                        .copyWith(color: AppTheme.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${restaurant.deliveryTime} • ${restaurant.category}',
                    style: AppTheme.labelSm.copyWith(
                        color: AppTheme.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Recommended meals horizontal list ─────────────────────────────────────────
class _RecommendedMealsList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mealsAsync = ref.watch(recommendedMealsProvider);

    return SizedBox(
      height: 220,
      child: mealsAsync.when(
        loading: () => ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.marginMobile),
          itemCount: 3,
          separatorBuilder: (_, __) =>
              const SizedBox(width: AppTheme.gutterMobile),
          itemBuilder: (_, __) => _FoodCardSkeleton(),
        ),
        error: (_, __) => const SizedBox.shrink(),
        data: (meals) {
          if (meals.isEmpty) return _EmptyMealsPlaceholder();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.marginMobile),
            itemCount: meals.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: AppTheme.gutterMobile),
            itemBuilder: (_, i) => _FoodCard(food: meals[i]),
          );
        },
      ),
    );
  }
}

class _FoodCard extends ConsumerWidget {
  final FoodModel food;
  const _FoodCard({required this.food});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.foodPath(food.id)),
      child: Container(
        width: 152,
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius:
              BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            _FoodImage(imageUrl: food.imageUrl),
            // Info
            Padding(
              padding: const EdgeInsets.all(AppTheme.spaceSm + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    style: AppTheme.labelLg
                        .copyWith(color: AppTheme.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    food.formattedPrice,
                    style: AppTheme.labelSm.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Add to cart button
                  SizedBox(
                    width: double.infinity,
                    height: 30,
                    child: ElevatedButton(
                      onPressed: () {
                        ref.read(cartProvider.notifier).addItem(
                              CartItem(
                                foodId: food.id,
                                name: food.name,
                                price: food.price,
                                imageUrl: food.imageUrl,
                                restaurantId: food.restaurantId,
                              ),
                            );
                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          SnackBar(
                            content:
                                Text('${food.name} added to cart'),
                            duration:
                                const Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppTheme.tertiary,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                      AppTheme.radiusMd),
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            AppTheme.secondaryContainer,
                        foregroundColor:
                            AppTheme.onSecondaryContainer,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              AppTheme.radiusMd),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        'Add to Cart',
                        style: AppTheme.labelSm.copyWith(
                            color:
                                AppTheme.onSecondaryContainer),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared image widgets ───────────────────────────────────────────────────────
class _RestaurantImage extends StatelessWidget {
  final String imageUrl;
  final double height;
  const _RestaurantImage(
      {required this.imageUrl, required this.height});

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        height: height,
        width: double.infinity,
        color: AppTheme.surfaceContainer,
        child: const Icon(Icons.restaurant_rounded,
            size: 40, color: AppTheme.secondary),
      );
    }
    return Image.network(
      imageUrl,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        height: height,
        color: AppTheme.surfaceContainer,
        child: const Icon(Icons.restaurant_rounded,
            size: 40, color: AppTheme.secondary),
      ),
    );
  }
}

class _FoodImage extends StatelessWidget {
  final String imageUrl;
  const _FoodImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        height: 104,
        color: AppTheme.surfaceContainer,
        child: const Icon(Icons.fastfood_rounded,
            size: 32, color: AppTheme.secondary),
      );
    }
    return Image.network(
      imageUrl,
      height: 104,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        height: 104,
        color: AppTheme.surfaceContainer,
        child: const Icon(Icons.fastfood_rounded,
            size: 32, color: AppTheme.secondary),
      ),
    );
  }
}

// ── Rating badge ───────────────────────────────────────────────────────────────
class _RatingBadge extends StatelessWidget {
  final double rating;
  final bool small;
  const _RatingBadge({required this.rating, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 6 : 8,
        vertical: small ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(230),
        borderRadius:
            BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded,
              color: AppTheme.primary, size: small ? 13 : 16),
          const SizedBox(width: 3),
          Text(
            rating.toStringAsFixed(1),
            style: AppTheme.labelSm.copyWith(
              color: AppTheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Free delivery badge ────────────────────────────────────────────────────────
class _FreeDeliveryBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceSm + 2,
          vertical: AppTheme.spaceXs),
      decoration: BoxDecoration(
        color: AppTheme.tertiaryContainer,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Text(
        'Free Delivery',
        style: AppTheme.labelSm
            .copyWith(color: AppTheme.onPrimary),
      ),
    );
  }
}

// ── Skeleton loaders ───────────────────────────────────────────────────────────
class _RestaurantCardSkeleton extends StatelessWidget {
  final double height;
  const _RestaurantCardSkeleton({required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
      ),
    );
  }
}

class _FoodCardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 152,
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
      ),
    );
  }
}

// ── Empty meals placeholder ────────────────────────────────────────────────────
class _EmptyMealsPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.fastfood_outlined,
              size: 36, color: AppTheme.secondary),
          const SizedBox(height: AppTheme.spaceSm),
          Text('No meals yet',
              style: AppTheme.bodyMd
                  .copyWith(color: AppTheme.secondary)),
        ],
      ),
    );
  }
}

// ── Bottom navigation bar ──────────────────────────────────────────────────────
class _BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final int cartCount;
  final ValueChanged<int> onTap;

  const _BottomNavBar({
    required this.currentIndex,
    required this.cartCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 12,
              offset: Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  isActive: currentIndex == 0,
                  onTap: () => onTap(0)),
              _NavItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'Orders',
                  isActive: currentIndex == 1,
                  onTap: () => onTap(1)),
              _NavItemBadge(
                  icon: Icons.shopping_cart_rounded,
                  label: 'Cart',
                  isActive: currentIndex == 2,
                  badge: cartCount,
                  onTap: () => onTap(2)),
              _NavItem(
                  icon: Icons.person_rounded,
                  label: 'Profile',
                  isActive: currentIndex == 3,
                  onTap: () => onTap(3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd, vertical: 6),
        decoration: isActive
            ? BoxDecoration(
                color: AppTheme.secondaryContainer,
                borderRadius: BorderRadius.circular(
                    AppTheme.radiusFull),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 24,
                color: isActive
                    ? AppTheme.primary
                    : AppTheme.secondary),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTheme.labelSm.copyWith(
                color: isActive
                    ? AppTheme.primary
                    : AppTheme.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItemBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final int badge;
  final VoidCallback onTap;

  const _NavItemBadge({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd, vertical: 6),
        decoration: isActive
            ? BoxDecoration(
                color: AppTheme.secondaryContainer,
                borderRadius: BorderRadius.circular(
                    AppTheme.radiusFull),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon,
                    size: 24,
                    color: isActive
                        ? AppTheme.primary
                        : AppTheme.secondary),
                if (badge > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTheme.labelSm.copyWith(
                color: isActive
                    ? AppTheme.primary
                    : AppTheme.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}