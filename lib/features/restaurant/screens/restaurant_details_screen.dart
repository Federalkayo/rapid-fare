import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../cart/models/cart_item_model.dart';
import '../../cart/providers/cart_provider.dart';
import '../../home/providers/restaurants_provider.dart';
import '../models/food_model.dart';
import '../models/restaurant_model.dart';

const _menuCategories = [
  'Full Menu', 'Popular', 'Main Course', 'Beverages', 'Desserts',
];

final _selectedMenuCategoryProvider =
    StateProvider.autoDispose<String>((ref) => 'Full Menu');
final _isFavouriteProvider =
    StateProvider.autoDispose<bool>((ref) => false);

class RestaurantDetailsScreen extends ConsumerWidget {
  final String restaurantId;
  const RestaurantDetailsScreen({super.key, required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantAsync = ref.watch(restaurantByIdProvider(restaurantId));
    final menuAsync       = ref.watch(restaurantMenuProvider(restaurantId));
    final cartCount       = ref.watch(cartItemCountProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: restaurantAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => _ErrorBody(message: e.toString()),
        data: (restaurant) {
          if (restaurant == null) {
            return const _ErrorBody(message: 'Restaurant not found.');
          }

          return Stack(
            children: [
              // ── Main content — NO SliverAppBar, manual layout ──────────
              Column(
                children: [
                  // Hero image with overlaid back/share/fav buttons
                  _HeroSection(restaurant: restaurant),

                  // Info card — sits directly below image, no transform tricks
                  _InfoCard(restaurant: restaurant),

                  // Category tabs — always visible, always scrollable
                  _CategoryTabs(),

                  // Menu list — takes remaining space
                  Expanded(
                    child: menuAsync.when(
                      loading: () => const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.primary)),
                      error: (e, _) => Center(
                          child: Text('Error loading menu: $e')),
                      data: (items) => _MenuList(
                          items: items,
                          restaurantId: restaurantId),
                    ),
                  ),
                ],
              ),

              // View Cart FAB
              if (cartCount > 0)
                Positioned(
                  bottom: 24,
                  left: AppTheme.marginMobile,
                  right: AppTheme.marginMobile,
                  child: _ViewCartButton(cartCount: cartCount),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── Hero: 240px image + floating buttons ──────────────────────────────────────
class _HeroSection extends ConsumerWidget {
  final RestaurantModel restaurant;
  const _HeroSection({required this.restaurant});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(_isFavouriteProvider);

    return SizedBox(
      height: 240,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Image
          restaurant.imageUrl.isEmpty
              ? Container(
                  color: AppTheme.surfaceContainer,
                  child: const Icon(Icons.restaurant_rounded,
                      size: 64, color: AppTheme.secondary))
              : Image.network(
                  restaurant.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                      color: AppTheme.surfaceContainer,
                      child: const Icon(Icons.restaurant_rounded,
                          size: 64, color: AppTheme.secondary)),
                ),

          // Gradient so buttons stay readable
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99000000), Colors.transparent],
                stops: [0.0, 0.5],
              ),
            ),
          ),

          // Buttons row — inside SafeArea so status bar doesn't overlap
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceMd, vertical: AppTheme.spaceXs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _GlassBtn(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => context.pop()),
                  Row(
                    children: [
                      _GlassBtn(
                        icon: Icons.share_rounded,
                        onTap: () {
                          Clipboard.setData(ClipboardData(
                              text:
                                  '${restaurant.name} on Crave — ${restaurant.rating}⭐'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            _snack('Link copied!', AppTheme.tertiary),
                          );
                        },
                      ),
                      const SizedBox(width: AppTheme.spaceSm),
                      _GlassBtn(
                        icon: isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        iconColor: isFav ? Colors.red : null,
                        onTap: () {
                          ref
                              .read(_isFavouriteProvider.notifier)
                              .state = !isFav;
                          ScaffoldMessenger.of(context).showSnackBar(
                            _snack(
                              isFav
                                  ? 'Removed from favourites'
                                  : '${restaurant.name} saved ❤️',
                              isFav
                                  ? AppTheme.secondary
                                  : AppTheme.primary,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  SnackBar _snack(String msg, Color bg) => SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      );
}

class _GlassBtn extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;
  const _GlassBtn(
      {required this.icon, this.iconColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
            color: Colors.white.withAlpha(220),
            shape: BoxShape.circle),
        child: Icon(icon, size: 20,
            color: iconColor ?? AppTheme.onSurface),
      ),
    );
  }
}

// ── Info card — plain widget, no offset tricks ─────────────────────────────────
class _InfoCard extends StatelessWidget {
  final RestaurantModel restaurant;
  const _InfoCard({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppTheme.marginMobile, AppTheme.spaceLg,
          AppTheme.marginMobile, AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppTheme.background,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 4,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name + rating
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(restaurant.name,
                        style: AppTheme.headlineLgMobile
                            .copyWith(color: AppTheme.onSurface)),
                    const SizedBox(height: 4),
                    Text(
                        '${restaurant.category} • ${restaurant.priceRange}',
                        style: AppTheme.bodyMd
                            .copyWith(color: AppTheme.secondary)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: AppTheme.tertiaryContainer,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMd)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 16, color: AppTheme.onPrimary),
                    const SizedBox(width: 4),
                    Text(restaurant.rating.toStringAsFixed(1),
                        style: AppTheme.labelLg
                            .copyWith(color: AppTheme.onPrimary)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spaceMd),
          const Divider(color: AppTheme.surfaceContainerHigh, height: 1),
          const SizedBox(height: AppTheme.spaceMd),

          // Stats row
          Row(
            children: [
              _Stat(icon: Icons.schedule_rounded,
                  label: 'DELIVERY', value: restaurant.deliveryTime),
              Container(width: 1, height: 32,
                  color: AppTheme.surfaceContainerHigh,
                  margin: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceLg)),
              _Stat(
                icon: Icons.delivery_dining_rounded,
                label: 'FEE',
                value: restaurant.freeDelivery ? 'Free' : '\$2.99',
              ),
              if (!restaurant.isOpen) ...[
                Container(width: 1, height: 32,
                    color: AppTheme.surfaceContainerHigh,
                    margin: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceLg)),
                _Stat(icon: Icons.lock_clock_rounded,
                    label: 'STATUS', value: 'Closed'),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _Stat(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primary, size: 22),
        const SizedBox(width: AppTheme.spaceSm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: AppTheme.labelSm.copyWith(
                    color: AppTheme.secondary, letterSpacing: 0.8)),
            Text(value,
                style: AppTheme.titleMd
                    .copyWith(color: AppTheme.onSurface)),
          ],
        ),
      ],
    );
  }
}

// ── Category tabs — plain horizontal scroll, no SliverDelegate ────────────────
class _CategoryTabs extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_selectedMenuCategoryProvider);
    return Container(
      color: AppTheme.background,
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.marginMobile, vertical: 8),
        itemCount: _menuCategories.length,
        separatorBuilder: (_, __) =>
            const SizedBox(width: AppTheme.spaceSm),
        itemBuilder: (_, i) {
          final cat = _menuCategories[i];
          final isActive = cat == selected;
          return GestureDetector(
            onTap: () => ref
                .read(_selectedMenuCategoryProvider.notifier)
                .state = cat,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceMd, vertical: 6),
              decoration: BoxDecoration(
                color: isActive
                    ? AppTheme.primaryContainer
                    : AppTheme.surfaceContainer,
                borderRadius:
                    BorderRadius.circular(AppTheme.radiusFull),
              ),
              child: Text(cat,
                  style: AppTheme.labelLg.copyWith(
                    color: isActive
                        ? AppTheme.onPrimary
                        : AppTheme.secondary,
                  )),
            ),
          );
        },
      ),
    );
  }
}

// ── Menu list — scrollable, grouped by category ───────────────────────────────
class _MenuList extends ConsumerWidget {
  final List<FoodModel> items;
  final String restaurantId;
  const _MenuList(
      {required this.items, required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_selectedMenuCategoryProvider);

    // Filter — case-insensitive, trim whitespace
    final filtered = selected == 'Full Menu'
        ? items
        : items.where((i) {
            final cat = i.category.trim().toLowerCase();
            final sel = selected.trim().toLowerCase();
            // Also match partial: "Main Course" matches "main"
            return cat == sel ||
                cat.contains(sel) ||
                sel.contains(cat);
          }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.restaurant_menu_outlined,
                size: 48, color: AppTheme.secondary),
            const SizedBox(height: AppTheme.spaceMd),
            Text('No items in $selected yet',
                style: AppTheme.bodyLg
                    .copyWith(color: AppTheme.secondary)),
            if (selected != 'Full Menu') ...[
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'Add items with category "$selected" in Firestore',
                style: AppTheme.bodyMd
                    .copyWith(color: AppTheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      );
    }

    // Group by category for Full Menu view
    if (selected == 'Full Menu') {
      final groups = <String, List<FoodModel>>{};
      for (final item in filtered) {
        groups.putIfAbsent(item.category, () => []).add(item);
      }

      return ListView(
        padding: EdgeInsets.fromLTRB(
            AppTheme.marginMobile, 0,
            AppTheme.marginMobile,
            cartCount(ref) > 0 ? 100 : 24),
        children: [
          for (final entry in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(
                  top: AppTheme.spaceLg, bottom: AppTheme.spaceMd),
              child: Text(entry.key,
                  style: AppTheme.titleLg
                      .copyWith(color: AppTheme.onSurface)),
            ),
            for (final item in entry.value)
              Padding(
                padding:
                    const EdgeInsets.only(bottom: AppTheme.spaceMd),
                child: _MenuItemCard(
                    item: item, restaurantId: restaurantId),
              ),
          ],
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
          AppTheme.marginMobile, AppTheme.spaceMd,
          AppTheme.marginMobile,
          cartCount(ref) > 0 ? 100 : 24),
      itemCount: filtered.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: AppTheme.spaceMd),
      itemBuilder: (_, i) =>
          _MenuItemCard(item: filtered[i], restaurantId: restaurantId),
    );
  }

  int cartCount(WidgetRef ref) => ref.watch(cartItemCountProvider);
}

// ── Menu item card ─────────────────────────────────────────────────────────────
class _MenuItemCard extends ConsumerWidget {
  final FoodModel item;
  final String restaurantId;
  const _MenuItemCard(
      {required this.item, required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.foodPath(item.id)),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    if (item.isOrganic) ...[
                      const Icon(Icons.eco_rounded,
                          size: 14, color: AppTheme.tertiary),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(item.name,
                          style: AppTheme.titleMd
                              .copyWith(color: AppTheme.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ]),
                  const SizedBox(height: AppTheme.spaceXs),
                  Text(item.description,
                      style: AppTheme.bodyMd
                          .copyWith(color: AppTheme.secondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: AppTheme.spaceMd),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(item.formattedPrice,
                          style: AppTheme.titleMd.copyWith(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w700)),
                      _AddBtn(item: item, restaurantId: restaurantId),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTheme.spaceMd),
            _ItemImg(imageUrl: item.imageUrl),
          ],
        ),
      ),
    );
  }
}

class _ItemImg extends StatelessWidget {
  final String imageUrl;
  const _ItemImg({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: imageUrl.isEmpty
          ? Container(
              width: 88, height: 88,
              color: AppTheme.surfaceContainer,
              child: const Icon(Icons.fastfood_rounded,
                  size: 30, color: AppTheme.secondary))
          : Image.network(imageUrl,
              width: 88, height: 88, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                  width: 88, height: 88,
                  color: AppTheme.surfaceContainer,
                  child: const Icon(Icons.fastfood_rounded,
                      size: 30, color: AppTheme.secondary))),
    );
  }
}

class _AddBtn extends ConsumerWidget {
  final FoodModel item;
  final String restaurantId;
  const _AddBtn({required this.item, required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inCart =
        ref.watch(cartProvider).any((i) => i.foodId == item.id);
    return GestureDetector(
      onTap: () {
        ref.read(cartProvider.notifier).addItem(CartItem(
          foodId: item.id,
          restaurantId: restaurantId,
          name: item.name,
          price: item.price,
          imageUrl: item.imageUrl,
        ));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${item.name} added'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.tertiary,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        ));
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: inCart
              ? AppTheme.tertiary
              : AppTheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          inCart ? Icons.check_rounded : Icons.add_rounded,
          color: AppTheme.onPrimary, size: 20),
      ),
    );
  }
}

class _ViewCartButton extends ConsumerWidget {
  final int cartCount;
  const _ViewCartButton({required this.cartCount});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtotal = ref.watch(cartSubtotalStringProvider);
    return GestureDetector(
      onTap: () => context.push(AppRoutes.cart),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceLg, vertical: AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: AppTheme.primaryContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          boxShadow: const [
            BoxShadow(color: Color(0x44FF6B00),
                blurRadius: 16, offset: Offset(0, 6))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.shopping_bag_rounded,
                color: AppTheme.onPrimary, size: 22),
            const SizedBox(width: AppTheme.spaceSm),
            Text('View Cart ($cartCount)',
                style: AppTheme.titleMd
                    .copyWith(color: AppTheme.onPrimary)),
            const Spacer(),
            Text(subtotal,
                style: AppTheme.titleMd.copyWith(
                    color: AppTheme.onPrimary.withAlpha(204))),
          ],
        ),
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  final String message;
  const _ErrorBody({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 48, color: AppTheme.error),
          const SizedBox(height: AppTheme.spaceMd),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.marginMobile),
            child: Text(message,
                textAlign: TextAlign.center,
                style: AppTheme.bodyLg
                    .copyWith(color: AppTheme.secondary)),
          ),
          const SizedBox(height: AppTheme.spaceLg),
          ElevatedButton(
              onPressed: () => context.pop(),
              child: const Text('Go back')),
        ],
      ),
    );
  }
}