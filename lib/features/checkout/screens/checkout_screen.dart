import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/models/cart_item_model.dart';
import '../../cart/providers/cart_provider.dart';

// ── Local state ────────────────────────────────────────────────────────────────
enum _PaymentMethod { applePay, card }

class _CheckoutState {
  final _PaymentMethod paymentMethod;
  final String deliveryNote;
  final bool isPlacingOrder;
  final String? error;

  const _CheckoutState({
    this.paymentMethod = _PaymentMethod.applePay,
    this.deliveryNote  = '',
    this.isPlacingOrder = false,
    this.error,
  });

  _CheckoutState copyWith({
    _PaymentMethod? paymentMethod,
    String? deliveryNote,
    bool? isPlacingOrder,
    String? error,
  }) => _CheckoutState(
    paymentMethod:   paymentMethod   ?? this.paymentMethod,
    deliveryNote:    deliveryNote    ?? this.deliveryNote,
    isPlacingOrder:  isPlacingOrder  ?? this.isPlacingOrder,
    error:           error,
  );
}

class _CheckoutNotifier extends StateNotifier<_CheckoutState> {
  _CheckoutNotifier() : super(const _CheckoutState());

  void setPayment(_PaymentMethod m) =>
      state = state.copyWith(paymentMethod: m);

  void setNote(String note) =>
      state = state.copyWith(deliveryNote: note);

  Future<String?> placeOrder({
    required String uid,
    required List<CartItem> items,
    required double subtotal,
  }) async {
    state = state.copyWith(isPlacingOrder: true, error: null);
    try {
      const deliveryFee = 0.0;
      const serviceFee  = 1.50;
      final total       = subtotal + deliveryFee + serviceFee;

      final ref = await FirebaseFirestore.instance
          .collection('orders')
          .add({
        'uid':         uid,
        'items':       items.map((i) => {
          'foodId':       i.foodId,
          'restaurantId': i.restaurantId,
          'name':         i.name,
          'price':        i.price,
          'quantity':     i.quantity,
          'imageUrl':     i.imageUrl,
        }).toList(),
        'subtotal':    subtotal,
        'deliveryFee': deliveryFee,
        'serviceFee':  serviceFee,
        'total':       total,
        'paymentMethod': state.paymentMethod == _PaymentMethod.applePay
            ? 'Apple Pay' : 'Mastercard',
        'deliveryNote':  state.deliveryNote,
        'status':    'placed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      state = state.copyWith(isPlacingOrder: false);
      return ref.id;
    } catch (e) {
      state = state.copyWith(
        isPlacingOrder: false,
        error: 'Failed to place order. Please try again.',
      );
      return null;
    }
  }
}

final _checkoutProvider =
    StateNotifierProvider.autoDispose<_CheckoutNotifier, _CheckoutState>(
  (ref) => _CheckoutNotifier(),
);

// ── Screen ─────────────────────────────────────────────────────────────────────
class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems   = ref.watch(cartProvider);
    final checkoutState = ref.watch(_checkoutProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          _AmbientBlobs(),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _AppBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.marginMobile, AppTheme.spaceLg,
                      AppTheme.marginMobile, 120,
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        // Delivery address
                        _DeliveryAddressSection(),
                        const SizedBox(height: AppTheme.spaceLg),

                        // Payment method
                        _PaymentMethodSection(),
                        const SizedBox(height: AppTheme.spaceLg),

                        // Order summary
                        _OrderSummarySection(items: cartItems),

                        // Error
                        if (checkoutState.error != null) ...[
                          const SizedBox(height: AppTheme.spaceMd),
                          _ErrorBanner(
                              message: checkoutState.error!),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Place Order button pinned at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _PlaceOrderButton(
              isLoading: checkoutState.isPlacingOrder,
              onPressed: () =>
                  _handlePlaceOrder(context, ref, cartItems),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePlaceOrder(
    BuildContext context,
    WidgetRef ref,
    List<CartItem> items,
  ) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) {
      context.go(AppRoutes.login);
      return;
    }
    if (items.isEmpty) return;

    final subtotal = ref.read(cartSubtotalProvider);
    final orderId  = await ref
        .read(_checkoutProvider.notifier)
        .placeOrder(uid: uid, items: items, subtotal: subtotal);

    if (orderId != null && context.mounted) {
      // Clear the cart
      ref.read(cartProvider.notifier).clearCart();
      // Go to tracking screen
      context.go(AppRoutes.tracking);
    }
  }
}

// ── App bar ────────────────────────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceSm, AppTheme.spaceSm,
        AppTheme.marginMobile, AppTheme.spaceSm,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppTheme.onSurface,
            onPressed: () => context.pop(),
          ),
          Text(
            'Checkout',
            style: AppTheme.headlineLgMobile.copyWith(
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Delivery address ───────────────────────────────────────────────────────────
class _DeliveryAddressSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final address = (profile?.savedAddresses.isNotEmpty ?? false)
        ? profile!.savedAddresses.first
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Delivery Address',
                style: AppTheme.titleMd
                    .copyWith(color: AppTheme.onSurface)),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: AppTheme.primary),
              child: Text('Change',
                  style: AppTheme.labelLg
                      .copyWith(color: AppTheme.primary)),
            ),
          ],
        ),

        const SizedBox(height: AppTheme.spaceSm),

        // Address card
        Container(
          padding: const EdgeInsets.all(AppTheme.spaceMd),
          decoration: BoxDecoration(
            color: AppTheme.cardSurface,
            borderRadius:
                BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(
                      AppTheme.radiusMd),
                ),
                child: const Icon(Icons.location_on_rounded,
                    color: AppTheme.primary, size: 24),
              ),

              const SizedBox(width: AppTheme.spaceMd),

              // Address text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      address?.label ?? 'Home',
                      style: AppTheme.titleMd.copyWith(
                          color: AppTheme.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address?.address ??
                          '4521 Oakwood Avenue, Apt 4B\nLagos, Nigeria',
                      style: AppTheme.bodyMd.copyWith(
                          color: AppTheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppTheme.spaceMd),

        // Delivery note input
        Consumer(builder: (_, ref, __) {
          return Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainer,
              borderRadius:
                  BorderRadius.circular(AppTheme.radiusMd),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceMd,
              vertical: AppTheme.spaceXs,
            ),
            child: Row(
              children: [
                const Icon(Icons.notes_rounded,
                    color: AppTheme.secondary, size: 20),
                const SizedBox(width: AppTheme.spaceSm),
                Expanded(
                  child: TextField(
                    onChanged: (v) => ref
                        .read(_checkoutProvider.notifier)
                        .setNote(v),
                    style: AppTheme.bodyMd
                        .copyWith(color: AppTheme.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Add delivery note...',
                      hintStyle: AppTheme.bodyMd.copyWith(
                          color: AppTheme.secondary),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: AppTheme.spaceSm),
                      fillColor: Colors.transparent,
                      filled: false,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ── Payment method ─────────────────────────────────────────────────────────────
class _PaymentMethodSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_checkoutProvider).paymentMethod;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Payment Method',
            style: AppTheme.titleMd
                .copyWith(color: AppTheme.onSurface)),
        const SizedBox(height: AppTheme.spaceMd),

        // Apple Pay option
        _PaymentOption(
          icon: Icons.phone_iphone_rounded,
          iconBg: AppTheme.onSurface,
          iconColor: AppTheme.background,
          title: 'Apple Pay',
          subtitle: null,
          isSelected: selected == _PaymentMethod.applePay,
          onTap: () => ref
              .read(_checkoutProvider.notifier)
              .setPayment(_PaymentMethod.applePay),
        ),

        const SizedBox(height: AppTheme.spaceSm),

        // Mastercard option
        _PaymentOption(
          icon: Icons.credit_card_rounded,
          iconBg: AppTheme.secondaryContainer,
          iconColor: AppTheme.secondary,
          title: 'Mastercard',
          subtitle: '•••• 4242',
          isSelected: selected == _PaymentMethod.card,
          onTap: () => ref
              .read(_checkoutProvider.notifier)
              .setPayment(_PaymentMethod.card),
        ),
      ],
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius:
              BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isSelected
                ? AppTheme.primary
                : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            // Icon box
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(
                    AppTheme.radiusMd),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),

            const SizedBox(width: AppTheme.spaceMd),

            // Title + subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppTheme.titleMd
                          .copyWith(color: AppTheme.onSurface)),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: AppTheme.bodyMd.copyWith(
                            color: AppTheme.onSurfaceVariant)),
                ],
              ),
            ),

            // Radio dot
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.outlineVariant,
                  width: 2,
                ),
                color: isSelected
                    ? AppTheme.primary
                    : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: AppTheme.onPrimary)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Order summary ──────────────────────────────────────────────────────────────
class _OrderSummarySection extends ConsumerWidget {
  final List<CartItem> items;
  const _OrderSummarySection({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtotal   = ref.watch(cartSubtotalProvider);
    const delivery   = 0.0;
    const service    = 1.50;
    final total      = subtotal + delivery + service;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Order Summary',
            style: AppTheme.titleMd
                .copyWith(color: AppTheme.onSurface)),

        const SizedBox(height: AppTheme.spaceMd),

        Container(
          decoration: BoxDecoration(
            color: AppTheme.cardSurface,
            borderRadius:
                BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            children: [
              // Item rows
              ...items.asMap().entries.map((entry) {
                final i    = entry.key;
                final item = entry.value;
                return Column(
                  children: [
                    if (i > 0)
                      const Divider(
                          height: 1,
                          color: AppTheme.surfaceContainerHigh),
                    _OrderItemRow(item: item),
                  ],
                );
              }),

              // Totals
              const Divider(
                  height: 1,
                  color: AppTheme.surfaceContainerHigh),

              Padding(
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                child: Column(
                  children: [
                    _TotalRow(
                      label: 'Subtotal',
                      value:
                          '\$${subtotal.toStringAsFixed(2)}',
                      labelStyle: AppTheme.bodyMd.copyWith(
                          color: AppTheme.onSurfaceVariant),
                      valueStyle: AppTheme.bodyMd.copyWith(
                          color: AppTheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppTheme.spaceXs),
                    _TotalRow(
                      label: 'Delivery Fee',
                      value: 'Free',
                      labelStyle: AppTheme.bodyMd.copyWith(
                          color: AppTheme.onSurfaceVariant),
                      valueStyle: AppTheme.bodyMd.copyWith(
                          color: AppTheme.tertiary,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppTheme.spaceXs),
                    _TotalRow(
                      label: 'Service Fee',
                      value: '\$${service.toStringAsFixed(2)}',
                      labelStyle: AppTheme.bodyMd.copyWith(
                          color: AppTheme.onSurfaceVariant),
                      valueStyle: AppTheme.bodyMd.copyWith(
                          color: AppTheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    const Divider(
                        color: AppTheme.outlineVariant),
                    const SizedBox(height: AppTheme.spaceSm),
                    _TotalRow(
                      label: 'Total',
                      value:
                          '\$${total.toStringAsFixed(2)}',
                      labelStyle: AppTheme.titleLg.copyWith(
                          color: AppTheme.onSurface,
                          fontWeight: FontWeight.w700),
                      valueStyle: AppTheme.titleLg.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  final CartItem item;
  const _OrderItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          ClipRRect(
            borderRadius:
                BorderRadius.circular(AppTheme.radiusMd),
            child: item.imageUrl.isEmpty
                ? Container(
                    width: 64,
                    height: 64,
                    color: AppTheme.surfaceContainer,
                    child: const Icon(Icons.fastfood_rounded,
                        size: 24, color: AppTheme.secondary),
                  )
                : Image.network(item.imageUrl,
                    width: 64, height: 64, fit: BoxFit.cover),
          ),

          const SizedBox(width: AppTheme.spaceMd),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity}x ${item.name}',
                        style: AppTheme.titleMd.copyWith(
                            color: AppTheme.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      item.formattedLineTotal,
                      style: AppTheme.titleMd.copyWith(
                          color: AppTheme.onSurface),
                    ),
                  ],
                ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle labelStyle;
  final TextStyle valueStyle;

  const _TotalRow({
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

// ── Place Order button ─────────────────────────────────────────────────────────
class _PlaceOrderButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;
  const _PlaceOrderButton(
      {required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppTheme.marginMobile,
        AppTheme.spaceMd,
        AppTheme.marginMobile,
        AppTheme.spaceMd +
            MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppTheme.background,
        border: const Border(
          top: BorderSide(
              color: AppTheme.surfaceContainerHigh, width: 1),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryContainer,
            foregroundColor: AppTheme.onPrimary,
            shape: const StadiumBorder(),
            elevation: 0,
          ),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppTheme.onPrimary,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Place Order',
                        style: AppTheme.titleMd
                            .copyWith(color: AppTheme.onPrimary)),
                    const SizedBox(width: AppTheme.spaceSm),
                    const Icon(Icons.arrow_forward_rounded,
                        color: AppTheme.onPrimary, size: 22),
                  ],
                ),
        ),
      ),
    );
  }
}

// ── Error banner ───────────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      decoration: BoxDecoration(
        color: AppTheme.errorContainer,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppTheme.error, size: 18),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: Text(message,
                style: AppTheme.bodyMd
                    .copyWith(color: AppTheme.onErrorContainer)),
          ),
        ],
      ),
    );
  }
}

// ── Ambient blobs ──────────────────────────────────────────────────────────────
class _AmbientBlobs extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(children: [
        Positioned(
          top: MediaQuery.of(context).size.height * 0.08,
          right: -40,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primary.withAlpha(13),
            ),
          ),
        ),
        Positioned(
          bottom: MediaQuery.of(context).size.height * 0.18,
          left: -60,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.tertiary.withAlpha(13),
            ),
          ),
        ),
      ]),
    );
  }
}