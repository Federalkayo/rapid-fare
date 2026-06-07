import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../models/cart_item_model.dart';
import '../providers/cart_provider.dart';

// ── Payment method state ───────────────────────────────────────────────────────
enum _PaymentMethod { applePay, card }

final _paymentMethodProvider =
    StateProvider<_PaymentMethod>((ref) => _PaymentMethod.applePay);

// ── Screen ─────────────────────────────────────────────────────────────────────
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems = ref.watch(cartProvider);
    final isEmpty   = cartItems.isEmpty;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── App bar ──────────────────────────────────────────────
                _CartAppBar(),

                // ── Body ─────────────────────────────────────────────────
                Expanded(
                  child: isEmpty
                      ? const _EmptyCart()
                      : _CartBody(),
                ),
              ],
            ),
          ),

          // ── Checkout button pinned above bottom ──────────────────────────
          if (!isEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _CheckoutButton(),
            ),
        ],
      ),
    );
  }
}

// ── App bar ────────────────────────────────────────────────────────────────────
class _CartAppBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemCount = ref.watch(cartItemCountProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.marginMobile, AppTheme.spaceMd,
        AppTheme.marginMobile, AppTheme.spaceSm,
      ),
      child: Row(
        children: [
          // Back
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  size: 20, color: AppTheme.onSurface),
            ),
          ),

          const SizedBox(width: AppTheme.spaceMd),

          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Cart',
                    style: AppTheme.headlineLgMobile
                        .copyWith(color: AppTheme.onSurface)),
                if (itemCount > 0)
                  Text(
                    '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
                    style: AppTheme.bodyMd
                        .copyWith(color: AppTheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),

          // Clear all
          if (itemCount > 0)
            TextButton(
              onPressed: () => _showClearDialog(context, ref),
              style: TextButton.styleFrom(
                  foregroundColor: AppTheme.error,
                  padding: EdgeInsets.zero),
              child: Text('Clear all',
                  style: AppTheme.labelLg
                      .copyWith(color: AppTheme.error)),
            ),
        ],
      ),
    );
  }

  void _showClearDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(AppTheme.radiusLg)),
        title: Text('Clear cart?',
            style: AppTheme.titleLg
                .copyWith(color: AppTheme.onSurface)),
        content: Text(
          'All items will be removed from your cart.',
          style: AppTheme.bodyMd
              .copyWith(color: AppTheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: AppTheme.labelLg
                    .copyWith(color: AppTheme.secondary)),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(cartProvider.notifier).clearCart();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: AppTheme.onError,
              minimumSize: const Size(80, 40),
              shape: const StadiumBorder(),
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}

// ── Cart body: items + summary + payment ───────────────────────────────────────
class _CartBody extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems = ref.watch(cartProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.marginMobile, 0,
        AppTheme.marginMobile, 120, // space for checkout button
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Item list ──────────────────────────────────────────────────
          ...cartItems.map((item) => Padding(
                padding: const EdgeInsets.only(
                    bottom: AppTheme.spaceMd),
                child: _CartItemCard(item: item),
              )),

          const SizedBox(height: AppTheme.spaceLg),

          // ── Order summary ──────────────────────────────────────────────
          _OrderSummary(),

          const SizedBox(height: AppTheme.spaceLg),

          // ── Payment method ─────────────────────────────────────────────
          _PaymentMethodCard(),
        ],
      ),
    );
  }
}

// ── Cart item card ─────────────────────────────────────────────────────────────
class _CartItemCard extends ConsumerWidget {
  final CartItem item;
  const _CartItemCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: ValueKey(item.foodId),
      direction: DismissDirection.endToStart,
      background: _SwipeDeleteBackground(),
      onDismissed: (_) =>
          ref.read(cartProvider.notifier).removeItem(item.foodId),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius:
              BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: AppTheme.cardShadow,
        ),
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Food image
            _ItemImage(imageUrl: item.imageUrl),

            const SizedBox(width: AppTheme.spaceMd),

            // Name + customization + price + stepper
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text(
                    item.name,
                    style: AppTheme.titleMd
                        .copyWith(color: AppTheme.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Customization note
                  if (item.customization != null &&
                      item.customization!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.customization!,
                      style: AppTheme.bodyMd.copyWith(
                          color: AppTheme.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  const SizedBox(height: AppTheme.spaceSm),

                  // Price row + stepper
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item.formattedLineTotal,
                        style: AppTheme.titleMd.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      _QuantityStepper(item: item),
                    ],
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

// ── Item image ─────────────────────────────────────────────────────────────────
class _ItemImage extends StatelessWidget {
  final String imageUrl;
  const _ItemImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: imageUrl.isEmpty
          ? Container(
              width: 80,
              height: 80,
              color: AppTheme.surfaceContainer,
              child: const Icon(Icons.fastfood_rounded,
                  size: 28, color: AppTheme.secondary),
            )
          : Image.network(
              imageUrl,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 80,
                height: 80,
                color: AppTheme.surfaceContainer,
                child: const Icon(Icons.fastfood_rounded,
                    size: 28, color: AppTheme.secondary),
              ),
            ),
    );
  }
}

// ── Quantity stepper: — qty + ─────────────────────────────────────────────────
class _QuantityStepper extends ConsumerWidget {
  final CartItem item;
  const _QuantityStepper({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.secondaryContainer,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusFull),
      ),
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceXs,
          vertical: AppTheme.spaceXs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Decrement
          _StepperButton(
            icon: Icons.remove_rounded,
            filled: false,
            onTap: () => ref
                .read(cartProvider.notifier)
                .decrementItem(item.foodId),
          ),

          // Count
          SizedBox(
            width: 28,
            child: Text(
              '${item.quantity}',
              textAlign: TextAlign.center,
              style: AppTheme.labelLg
                  .copyWith(color: AppTheme.onSurface),
            ),
          ),

          // Increment
          _StepperButton(
            icon: Icons.add_rounded,
            filled: true,
            onTap: () => ref
                .read(cartProvider.notifier)
                .addItem(CartItem(
                  foodId:       item.foodId,
                  restaurantId: item.restaurantId,
                  name:         item.name,
                  price:        item.price,
                  imageUrl:     item.imageUrl,
                )),
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  const _StepperButton(
      {required this.icon,
      required this.filled,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: filled
              ? AppTheme.primary
              : AppTheme.surfaceContainerLowest,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18,
          color: filled
              ? AppTheme.onPrimary
              : AppTheme.primary,
        ),
      ),
    );
  }
}

// ── Swipe-to-delete red background ────────────────────────────────────────────
class _SwipeDeleteBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.errorContainer,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppTheme.spaceXl),
      child: const Icon(Icons.delete_outline_rounded,
          color: AppTheme.error, size: 28),
    );
  }
}

// ── Order summary ──────────────────────────────────────────────────────────────
class _OrderSummary extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtotal = ref.watch(cartSubtotalStringProvider);

    return Column(
      children: [
        _SummaryRow(
          label: 'Subtotal',
          value: subtotal,
          labelStyle: AppTheme.bodyLg
              .copyWith(color: AppTheme.onSurfaceVariant),
          valueStyle: AppTheme.bodyLg
              .copyWith(color: AppTheme.onSurface),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        _SummaryRow(
          label: 'Delivery Fee',
          value: 'Free',
          labelStyle: AppTheme.bodyLg
              .copyWith(color: AppTheme.onSurfaceVariant),
          valueStyle: AppTheme.bodyLg
              .copyWith(color: AppTheme.tertiary,
                  fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        const Divider(color: AppTheme.outlineVariant),
        const SizedBox(height: AppTheme.spaceSm),
        _SummaryRow(
          label: 'Total Amount',
          value: subtotal,
          labelStyle: AppTheme.titleLg
              .copyWith(color: AppTheme.onSurface),
          valueStyle: AppTheme.titleLg
              .copyWith(color: AppTheme.primary,
                  fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle labelStyle;
  final TextStyle valueStyle;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.labelStyle,
    required this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: labelStyle),
        Text(value, style: valueStyle),
      ],
    );
  }
}

// ── Payment method card ────────────────────────────────────────────────────────
class _PaymentMethodCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_paymentMethodProvider);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(30),
              borderRadius:
                  BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Icon(
              selected == _PaymentMethod.applePay
                  ? Icons.phone_iphone_rounded
                  : Icons.credit_card_rounded,
              color: AppTheme.onPrimary,
              size: 22,
            ),
          ),

          const SizedBox(width: AppTheme.spaceMd),

          // Label
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payment Method',
                  style: AppTheme.labelSm.copyWith(
                      color: AppTheme.onPrimary
                          .withAlpha(178)),
                ),
                Text(
                  selected == _PaymentMethod.applePay
                      ? 'Apple Pay •••• 4242'
                      : 'Mastercard •••• 1234',
                  style: AppTheme.titleMd
                      .copyWith(color: AppTheme.onPrimary),
                ),
              ],
            ),
          ),

          // Change button
          TextButton(
            onPressed: () => _showPaymentSheet(context, ref),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.onPrimary,
              padding: EdgeInsets.zero,
            ),
            child: Text(
              'Change',
              style: AppTheme.labelLg.copyWith(
                  color: AppTheme.onPrimary,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppTheme.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Payment Method',
                style: AppTheme.titleLg
                    .copyWith(color: AppTheme.onSurface)),
            const SizedBox(height: AppTheme.spaceLg),
            _PaymentOption(
              icon: Icons.phone_iphone_rounded,
              label: 'Apple Pay •••• 4242',
              isSelected:
                  ref.watch(_paymentMethodProvider) ==
                      _PaymentMethod.applePay,
              onTap: () {
                ref
                    .read(_paymentMethodProvider.notifier)
                    .state = _PaymentMethod.applePay;
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: AppTheme.spaceMd),
            _PaymentOption(
              icon: Icons.credit_card_rounded,
              label: 'Mastercard •••• 1234',
              isSelected:
                  ref.watch(_paymentMethodProvider) ==
                      _PaymentMethod.card,
              onTap: () {
                ref
                    .read(_paymentMethodProvider.notifier)
                    .state = _PaymentMethod.card;
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: AppTheme.spaceLg),
          ],
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primary.withAlpha(13)
              : AppTheme.surfaceContainer,
          borderRadius:
              BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected
                ? AppTheme.primary
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: isSelected
                    ? AppTheme.primary
                    : AppTheme.secondary,
                size: 24),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: Text(label,
                  style: AppTheme.titleMd.copyWith(
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.onSurface)),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded,
                  color: AppTheme.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Checkout button ────────────────────────────────────────────────────────────
class _CheckoutButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtotal = ref.watch(cartSubtotalStringProvider);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            AppTheme.background,
            AppTheme.background,
            AppTheme.background.withAlpha(0),
          ],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppTheme.marginMobile,
        AppTheme.spaceXl,
        AppTheme.marginMobile,
        AppTheme.spaceLg +
            MediaQuery.of(context).padding.bottom,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: () => context.push(AppRoutes.checkout),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryContainer,
            foregroundColor: AppTheme.onPrimary,
            shape: const StadiumBorder(),
            elevation: 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Checkout',
                style: AppTheme.titleMd
                    .copyWith(color: AppTheme.onPrimary),
              ),
              const SizedBox(width: AppTheme.spaceSm),
              Text(
                '• $subtotal',
                style: AppTheme.bodyMd.copyWith(
                    color:
                        AppTheme.onPrimary.withAlpha(204)),
              ),
              const SizedBox(width: AppTheme.spaceSm),
              const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.onPrimary, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty cart state ───────────────────────────────────────────────────────────
class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.marginMobile),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration circle
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: AppTheme.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shopping_cart_outlined,
                size: 72,
                color: AppTheme.onSecondaryContainer
                    .withAlpha(102),
              ),
            ),

            const SizedBox(height: AppTheme.spaceLg),

            Text(
              'Your cart is empty',
              style: AppTheme.headlineLgMobile
                  .copyWith(color: AppTheme.onSurface),
            ),

            const SizedBox(height: AppTheme.spaceSm),

            Text(
              "Looks like you haven't added anything\nto your cart yet.",
              textAlign: TextAlign.center,
              style: AppTheme.bodyLg
                  .copyWith(color: AppTheme.onSurfaceVariant),
            ),

            const SizedBox(height: AppTheme.spaceXl),

            // Browse restaurants CTA
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('Browse Restaurants'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}