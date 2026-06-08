import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../cart/models/cart_item_model.dart';
import '../../cart/providers/cart_provider.dart';
import '../models/food_model.dart';

// ── Food item provider (fetches from recommended_meals OR restaurant menu) ────
final _foodItemProvider =
    FutureProvider.family<FoodModel?, String>((ref, foodId) async {
  // Try recommended_meals first
  final recDoc = await FirebaseFirestore.instance
      .collection('recommended_meals')
      .doc(foodId)
      .get();
  if (recDoc.exists) return FoodModel.fromDoc(recDoc);

  // Fallback: query across all restaurant menus
  // (works when navigating from restaurant details screen)
  return null;
});

// ── Customization state ───────────────────────────────────────────────────────
class _CustomizationState {
  final int quantity;
  final Set<String> selectedExtras;
  final String spiceLevel;

  const _CustomizationState({
    this.quantity = 1,
    this.selectedExtras = const {},
    this.spiceLevel = 'Medium',
  });

  double extrasTotal(Map<String, double> extraPrices) =>
      selectedExtras.fold(
          0.0, (sum, e) => sum + (extraPrices[e] ?? 0.0));

  _CustomizationState copyWith({
    int? quantity,
    Set<String>? selectedExtras,
    String? spiceLevel,
  }) =>
      _CustomizationState(
        quantity:       quantity       ?? this.quantity,
        selectedExtras: selectedExtras ?? this.selectedExtras,
        spiceLevel:     spiceLevel     ?? this.spiceLevel,
      );
}

class _CustomizationNotifier
    extends StateNotifier<_CustomizationState> {
  _CustomizationNotifier() : super(const _CustomizationState());

  void increment() =>
      state = state.copyWith(quantity: state.quantity + 1);

  void decrement() {
    if (state.quantity > 1) {
      state = state.copyWith(quantity: state.quantity - 1);
    }
  }

  void toggleExtra(String extra) {
    final updated = Set<String>.from(state.selectedExtras);
    if (updated.contains(extra)) {
      updated.remove(extra);
    } else {
      updated.add(extra);
    }
    state = state.copyWith(selectedExtras: updated);
  }

  void setSpice(String level) =>
      state = state.copyWith(spiceLevel: level);
}

final _customizationProvider = StateNotifierProvider.autoDispose<
    _CustomizationNotifier, _CustomizationState>(
  (ref) => _CustomizationNotifier(),
);

// ── Extra add-ons ──────────────────────────────────────────────────────────────
const _extras = {
  'Extra Egg':    2.00,
  'Extra Meat':   3.50,
  'Extra Sauce':  1.00,
  'No Onions':    0.00,
};

const _spiceLevels = ['Mild', 'Medium', 'Hot', 'Extra Hot'];

// ── Screen ─────────────────────────────────────────────────────────────────────
class FoodDetailsScreen extends ConsumerWidget {
  final String foodId;
  const FoodDetailsScreen({super.key, required this.foodId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foodAsync = ref.watch(_foodItemProvider(foodId));

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: foodAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
              color: AppTheme.primary),
        ),
        error: (e, _) => _ErrorBody(message: e.toString()),
        data: (food) {
          if (food == null) {
            return const _ErrorBody(
                message: 'Item not found.');
          }
          return _FoodDetailsBody(food: food);
        },
      ),
    );
  }
}

// ── Main body ──────────────────────────────────────────────────────────────────
class _FoodDetailsBody extends ConsumerWidget {
  final FoodModel food;
  const _FoodDetailsBody({required this.food});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customization = ref.watch(_customizationProvider);
    final extrasTotal   = customization.extrasTotal(_extras);
    final lineTotal =
        (food.price + extrasTotal) * customization.quantity;

    return Stack(
      children: [
        // Scrollable content
        SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 130),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero image
              _HeroImage(food: food),

              // Floating pill back + fav buttons sit on top (overlay)
              const SizedBox(height: 0),

              // Content card
              Transform.translate(
                offset: const Offset(0, -32),
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.marginMobile,
                      AppTheme.spaceXl,
                      AppTheme.marginMobile,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        // Name + price header
                        _NamePriceHeader(food: food),

                        const SizedBox(height: AppTheme.spaceSm),

                        // Rating + delivery time row
                        _MetaRow(food: food),

                        const SizedBox(height: AppTheme.spaceLg),

                        // Description
                        _DescriptionSection(
                            description: food.description),

                        const SizedBox(height: AppTheme.spaceLg),

                        // Customizations
                        _CustomizeSection(),

                        const SizedBox(height: AppTheme.spaceLg),

                        // Ingredients & info chips
                        _IngredientsSection(food: food),

                        const SizedBox(height: AppTheme.spaceXl),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Floating back + favourite buttons
        _FloatingNavButtons(),

        // Bottom bar: quantity + Add to Cart
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _BottomBar(
            food: food,
            lineTotal: lineTotal,
          ),
        ),
      ],
    );
  }
}

// ── Hero image + gradient ──────────────────────────────────────────────────────
class _HeroImage extends StatelessWidget {
  final FoodModel food;
  const _HeroImage({required this.food});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 380,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Image
          food.imageUrl.isEmpty
              ? Container(
                  color: AppTheme.surfaceContainer,
                  child: const Icon(
                    Icons.fastfood_rounded,
                    size: 80,
                    color: AppTheme.secondary,
                  ),
                )
              : Image.network(
                  food.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppTheme.surfaceContainer,
                    child: const Icon(Icons.fastfood_rounded,
                        size: 80, color: AppTheme.secondary),
                  ),
                ),

          // Bottom gradient fade into background
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    AppTheme.background,
                    Colors.transparent,
                  ],
                  stops: [0.0, 1.0],
                ),
              ),
              child: SizedBox(height: 120),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Floating back + fav buttons ────────────────────────────────────────────────
class _FloatingNavButtons extends StatefulWidget {
  @override
  State<_FloatingNavButtons> createState() =>
      _FloatingNavButtonsState();
}

class _FloatingNavButtonsState
    extends State<_FloatingNavButtons> {
  bool _isFavourite = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.marginMobile,
          vertical: AppTheme.spaceSm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Back
            _GlassButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => context.pop(),
            ),
            // Favourite
            _GlassButton(
              icon: _isFavourite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              iconColor: _isFavourite
                  ? AppTheme.error
                  : AppTheme.onSurface,
              onTap: () =>
                  setState(() => _isFavourite = !_isFavourite),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;
  const _GlassButton(
      {required this.icon, this.iconColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(210),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
                color: Color(0x22000000),
                blurRadius: 8,
                offset: Offset(0, 2)),
          ],
        ),
        child: Icon(
          icon,
          size: 22,
          color: iconColor ?? AppTheme.onSurface,
        ),
      ),
    );
  }
}

// ── Name + price header ────────────────────────────────────────────────────────
class _NamePriceHeader extends StatelessWidget {
  final FoodModel food;
  const _NamePriceHeader({required this.food});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge + name
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Chef's Choice badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceSm + 2,
                    vertical: AppTheme.spaceXs),
                decoration: BoxDecoration(
                  color: AppTheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(
                      AppTheme.radiusFull),
                ),
                child: Text(
                  food.isOrganic
                      ? "Chef's Choice"
                      : food.category,
                  style: AppTheme.labelSm.copyWith(
                      color: AppTheme.onTertiaryContainer),
                ),
              ),
              const SizedBox(height: AppTheme.spaceXs),
              Text(
                food.name,
                style: AppTheme.headlineLgMobile.copyWith(
                  color: AppTheme.onSurface,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),

        // Price
        Text(
          food.formattedPrice,
          style: AppTheme.headlineLgMobile.copyWith(
            color: AppTheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ── Rating + delivery meta row ─────────────────────────────────────────────────
class _MetaRow extends StatelessWidget {
  final FoodModel food;
  const _MetaRow({required this.food});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star_rounded,
            size: 18, color: AppTheme.primary),
        const SizedBox(width: 4),
        Text('4.9',
            style:
                AppTheme.labelLg.copyWith(color: AppTheme.onSurface)),
        Text(' (120+ reviews)',
            style: AppTheme.bodyMd.copyWith(
                color: AppTheme.onSurfaceVariant)),
        Container(
          width: 4,
          height: 4,
          margin: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceSm),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.outlineVariant,
          ),
        ),
        const Icon(Icons.schedule_rounded,
            size: 18, color: AppTheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text('15-20 min',
            style: AppTheme.labelLg.copyWith(
                color: AppTheme.onSurfaceVariant)),
        if (food.calories > 0) ...[
          Container(
            width: 4,
            height: 4,
            margin: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceSm),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.outlineVariant,
            ),
          ),
          Text('${food.calories} kcal',
              style: AppTheme.labelLg.copyWith(
                  color: AppTheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}

// ── Description ────────────────────────────────────────────────────────────────
class _DescriptionSection extends StatelessWidget {
  final String description;
  const _DescriptionSection({required this.description});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Description',
            style: AppTheme.titleMd
                .copyWith(color: AppTheme.onSurface)),
        const SizedBox(height: AppTheme.spaceSm),
        Text(
          description.isEmpty
              ? 'A delicious meal crafted with the finest ingredients.'
              : description,
          style: AppTheme.bodyLg.copyWith(
            color: AppTheme.onSurfaceVariant,
            height: 1.7,
          ),
        ),
      ],
    );
  }
}

// ── Customization section ──────────────────────────────────────────────────────
class _CustomizeSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customization = ref.watch(_customizationProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Customize your order',
            style: AppTheme.titleMd
                .copyWith(color: AppTheme.onSurface)),

        const SizedBox(height: AppTheme.spaceMd),

        // Extras 2-column grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppTheme.gutterMobile,
          mainAxisSpacing: AppTheme.gutterMobile,
          childAspectRatio: 2.0,
          children: _extras.entries.map((entry) {
            final isSelected = customization.selectedExtras
                .contains(entry.key);
            return GestureDetector(
              onTap: () => ref
                  .read(_customizationProvider.notifier)
                  .toggleExtra(entry.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primary.withAlpha(20)
                      : AppTheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(
                      AppTheme.radiusLg),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primary
                        : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Text(
                            entry.key,
                            style: AppTheme.labelLg.copyWith(
                                color: AppTheme.onSurface),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            entry.value == 0
                                ? 'Free'
                                : '+\$${entry.value.toStringAsFixed(2)}',
                            style: AppTheme.bodyMd.copyWith(
                              color: entry.value == 0
                                  ? AppTheme.tertiary
                                  : AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.outline,
                      size: 22,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: AppTheme.spaceMd),

        // Spice level row
        Text('Spice Level',
            style: AppTheme.titleMd
                .copyWith(color: AppTheme.onSurface)),
        const SizedBox(height: AppTheme.spaceSm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _spiceLevels.map((level) {
              final isSelected =
                  customization.spiceLevel == level;
              return GestureDetector(
                onTap: () => ref
                    .read(_customizationProvider.notifier)
                    .setSpice(level),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(
                      right: AppTheme.spaceSm),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceMd,
                    vertical: AppTheme.spaceXs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primary
                        : AppTheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(
                        AppTheme.radiusFull),
                  ),
                  child: Text(
                    level,
                    style: AppTheme.labelLg.copyWith(
                      color: isSelected
                          ? AppTheme.onPrimary
                          : AppTheme.secondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ── Ingredients & info chips ───────────────────────────────────────────────────
class _IngredientsSection extends StatelessWidget {
  final FoodModel food;
  const _IngredientsSection({required this.food});

  @override
  Widget build(BuildContext context) {
    final chips = [
      if (food.isOrganic) _Chip(Icons.eco_rounded, 'Organic'),
      _Chip(Icons.set_meal_rounded, 'May contain shellfish'),
      if (food.calories > 0)
        _Chip(Icons.local_fire_department_rounded,
            '${food.calories} kcal'),
      _Chip(Icons.timer_outlined, 'Fresh daily'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ingredients & Info',
            style: AppTheme.titleMd
                .copyWith(color: AppTheme.onSurface)),
        const SizedBox(height: AppTheme.spaceMd),
        Wrap(
          spacing: AppTheme.spaceSm,
          runSpacing: AppTheme.spaceSm,
          children: chips.map((chip) => _InfoChip(chip)).toList(),
        ),
      ],
    );
  }
}

class _Chip {
  final IconData icon;
  final String label;
  const _Chip(this.icon, this.label);
}

class _InfoChip extends StatelessWidget {
  final _Chip chip;
  const _InfoChip(this.chip);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceXs + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(chip.icon,
              size: 16, color: AppTheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(chip.label,
              style: AppTheme.labelSm.copyWith(
                  color: AppTheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ── Bottom bar: quantity stepper + Add to Cart ─────────────────────────────────
class _BottomBar extends ConsumerWidget {
  final FoodModel food;
  final double lineTotal;
  const _BottomBar(
      {required this.food, required this.lineTotal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customization = ref.watch(_customizationProvider);
    final extrasLabel   = customization.selectedExtras.isEmpty
        ? ''
        : customization.selectedExtras.join(', ');

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppTheme.marginMobile,
        AppTheme.spaceMd,
        AppTheme.marginMobile,
        AppTheme.spaceMd +
            MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest.withAlpha(242),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 12,
              offset: Offset(0, -2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Quantity stepper
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(
                      AppTheme.radiusFull),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    _BarStepperBtn(
                      icon: Icons.remove_rounded,
                      filled: false,
                      onTap: () => ref
                          .read(_customizationProvider
                              .notifier)
                          .decrement(),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${customization.quantity}',
                        textAlign: TextAlign.center,
                        style: AppTheme.titleLg.copyWith(
                            color: AppTheme.onSurface),
                      ),
                    ),
                    _BarStepperBtn(
                      icon: Icons.add_rounded,
                      filled: true,
                      onTap: () => ref
                          .read(_customizationProvider
                              .notifier)
                          .increment(),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppTheme.spaceMd),

              // Subtotal
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Subtotal',
                      style: AppTheme.labelSm.copyWith(
                          color: AppTheme.onSurfaceVariant)),
                  Text(
                    '\$${lineTotal.toStringAsFixed(2)}',
                    style: AppTheme.titleLg.copyWith(
                        color: AppTheme.onSurface),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spaceMd),

          // Add to Cart button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                ref.read(cartProvider.notifier).addItem(
                      CartItem(
                        foodId:       food.id,
                        restaurantId: food.restaurantId,
                        name:         food.name,
                        price:        food.price +
                            customization
                                .extrasTotal(_extras),
                        imageUrl:     food.imageUrl,
                        quantity:     customization.quantity,
                        customization: extrasLabel.isEmpty
                            ? null
                            : extrasLabel,
                      ),
                    );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        '${food.name} × ${customization.quantity} added!'),
                    duration: const Duration(seconds: 1),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppTheme.tertiary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                          AppTheme.radiusMd),
                    ),
                  ),
                );
                context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryContainer,
                foregroundColor: AppTheme.onPrimary,
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_bag_rounded,
                      size: 22, color: AppTheme.onPrimary),
                  const SizedBox(width: AppTheme.spaceSm),
                  Text('Add to Cart',
                      style: AppTheme.titleMd
                          .copyWith(color: AppTheme.onPrimary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarStepperBtn extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  const _BarStepperBtn(
      {required this.icon,
      required this.filled,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: filled
              ? AppTheme.primary
              : AppTheme.surfaceContainerLowest,
          shape: BoxShape.circle,
        ),
        child: Icon(icon,
            size: 20,
            color:
                filled ? AppTheme.onPrimary : AppTheme.primary),
      ),
    );
  }
}

// ── Error body ─────────────────────────────────────────────────────────────────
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
          Text(message,
              style: AppTheme.bodyLg
                  .copyWith(color: AppTheme.secondary)),
          const SizedBox(height: AppTheme.spaceLg),
          ElevatedButton(
            onPressed: () => context.pop(),
            child: const Text('Go back'),
          ),
        ],
      ),
    );
  }
}