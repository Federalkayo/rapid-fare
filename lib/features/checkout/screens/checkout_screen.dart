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
  final String addressLine;
  final String addressLabel;

  const _CheckoutState({
    this.paymentMethod    = _PaymentMethod.applePay,
    this.deliveryNote     = '',
    this.isPlacingOrder   = false,
    this.error,
    this.addressLine      = '',
    this.addressLabel     = 'Home',
  });

  _CheckoutState copyWith({
    _PaymentMethod? paymentMethod,
    String? deliveryNote,
    bool? isPlacingOrder,
    String? error,
    String? addressLine,
    String? addressLabel,
  }) =>
      _CheckoutState(
        paymentMethod:  paymentMethod  ?? this.paymentMethod,
        deliveryNote:   deliveryNote   ?? this.deliveryNote,
        isPlacingOrder: isPlacingOrder ?? this.isPlacingOrder,
        error:          error,
        addressLine:    addressLine    ?? this.addressLine,
        addressLabel:   addressLabel   ?? this.addressLabel,
      );
}

class _CheckoutNotifier extends StateNotifier<_CheckoutState> {
  _CheckoutNotifier() : super(const _CheckoutState());

  void setPayment(_PaymentMethod m) =>
      state = state.copyWith(paymentMethod: m);
  void setNote(String n) => state = state.copyWith(deliveryNote: n);
  void setAddress(String label, String line) =>
      state = state.copyWith(addressLabel: label, addressLine: line);

  Future<String?> placeOrder({
    required String uid,
    required List<CartItem> items,
    required double subtotal,
  }) async {
    state = state.copyWith(isPlacingOrder: true, error: null);
    try {
      const delivery = 0.0;
      const service  = 1.50;
      final total    = subtotal + delivery + service;

      final ref = await FirebaseFirestore.instance
          .collection('orders')
          .add({
        'uid':         uid,
        'items': items.map((i) => {
          'foodId':       i.foodId,
          'restaurantId': i.restaurantId,
          'name':         i.name,
          'price':        i.price,
          'quantity':     i.quantity,
          'imageUrl':     i.imageUrl,
        }).toList(),
        'subtotal':      subtotal,
        'deliveryFee':   delivery,
        'serviceFee':    service,
        'total':         total,
        'paymentMethod': state.paymentMethod == _PaymentMethod.applePay
            ? 'Apple Pay' : 'Mastercard',
        'deliveryAddress': {
          'label':   state.addressLabel,
          'address': state.addressLine,
        },
        'deliveryNote': state.deliveryNote,
        'status':    'placed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Also increment totalOrders on the user document
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'totalOrders': FieldValue.increment(1)});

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

final _checkoutProvider = StateNotifierProvider.autoDispose<
    _CheckoutNotifier, _CheckoutState>(
  (ref) => _CheckoutNotifier(),
);

// ── Screen ─────────────────────────────────────────────────────────────────────
class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems     = ref.watch(cartProvider);
    final checkoutState = ref.watch(_checkoutProvider);

    // Pre-fill address from Firestore profile when available
    ref.listen(userProfileProvider, (_, next) {
      final profile = next.valueOrNull;
      if (profile != null &&
          profile.savedAddresses.isNotEmpty &&
          checkoutState.addressLine.isEmpty) {
        final first = profile.savedAddresses.first;
        ref.read(_checkoutProvider.notifier)
            .setAddress(first.label, first.address);
      }
    });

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
                        AppTheme.marginMobile, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DeliverySection(),
                        const SizedBox(height: AppTheme.spaceLg),
                        _PaymentSection(),
                        const SizedBox(height: AppTheme.spaceLg),
                        _SummarySection(items: cartItems),
                        if (checkoutState.error != null) ...[
                          const SizedBox(height: AppTheme.spaceMd),
                          _ErrorBanner(message: checkoutState.error!),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _PlaceOrderButton(
              isLoading: checkoutState.isPlacingOrder,
              onPressed: () => _onPlace(context, ref, cartItems),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onPlace(BuildContext context, WidgetRef ref,
      List<CartItem> items) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) { context.go(AppRoutes.login); return; }
    if (items.isEmpty) return;
    final subtotal = ref.read(cartSubtotalProvider);
    final orderId = await ref
        .read(_checkoutProvider.notifier)
        .placeOrder(uid: uid, items: items, subtotal: subtotal);
    if (orderId != null && context.mounted) {
      ref.read(cartProvider.notifier).clearCart();
      context.go(AppRoutes.tracking);
    }
  }
}

// ── App bar ────────────────────────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.spaceSm,
          AppTheme.spaceSm, AppTheme.marginMobile, AppTheme.spaceSm),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppTheme.onSurface,
            onPressed: () => context.pop(),
          ),
          Text('Checkout',
              style: AppTheme.headlineLgMobile.copyWith(
                  color: AppTheme.primary, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ── Delivery section with EDITABLE address ─────────────────────────────────────
class _DeliverySection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state   = ref.watch(_checkoutProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;

    final displayLabel = state.addressLabel.isNotEmpty
        ? state.addressLabel
        : 'Home';
    final displayAddr = state.addressLine.isNotEmpty
        ? state.addressLine
        : (profile?.savedAddresses.isNotEmpty == true
            ? profile!.savedAddresses.first.address
            : 'Tap to add delivery address');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Delivery Address',
                style: AppTheme.titleMd
                    .copyWith(color: AppTheme.onSurface)),
            TextButton(
              onPressed: () =>
                  _showAddressPicker(context, ref, profile),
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
        GestureDetector(
          onTap: () => _showAddressPicker(context, ref, profile),
          child: Container(
            padding: const EdgeInsets.all(AppTheme.spaceMd),
            decoration: BoxDecoration(
              color: AppTheme.cardSurface,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceContainer,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: const Icon(Icons.location_on_rounded,
                      color: AppTheme.primary, size: 24),
                ),
                const SizedBox(width: AppTheme.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayLabel,
                          style: AppTheme.titleMd
                              .copyWith(color: AppTheme.onSurface)),
                      const SizedBox(height: 2),
                      Text(displayAddr,
                          style: AppTheme.bodyMd.copyWith(
                              color: AppTheme.onSurfaceVariant),
                          maxLines: 2),
                    ],
                  ),
                ),
                const Icon(Icons.edit_rounded,
                    color: AppTheme.primary, size: 18),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppTheme.spaceMd),

        // Delivery note
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceMd, vertical: AppTheme.spaceXs),
          child: Row(
            children: [
              const Icon(Icons.notes_rounded,
                  color: AppTheme.secondary, size: 20),
              const SizedBox(width: AppTheme.spaceSm),
              Expanded(
                child: TextField(
                  onChanged: (v) =>
                      ref.read(_checkoutProvider.notifier).setNote(v),
                  style: AppTheme.bodyMd
                      .copyWith(color: AppTheme.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Add delivery note (gate code, etc.)...',
                    hintStyle: AppTheme.bodyMd
                        .copyWith(color: AppTheme.secondary),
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
        ),
      ],
    );
  }

  void _showAddressPicker(BuildContext context, WidgetRef ref,
      dynamic profile) {
    final labelCtrl   = TextEditingController();
    final addressCtrl = TextEditingController();
    final current     = ref.read(_checkoutProvider);
    labelCtrl.text   = current.addressLabel;
    addressCtrl.text = current.addressLine;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppTheme.marginMobile, AppTheme.spaceLg,
          AppTheme.marginMobile,
          AppTheme.spaceLg + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Delivery Address',
                style: AppTheme.titleLg
                    .copyWith(color: AppTheme.onSurface)),
            const SizedBox(height: AppTheme.spaceLg),

            // Saved addresses as quick-select chips
            if (profile?.savedAddresses?.isNotEmpty == true) ...[
              Text('Saved addresses',
                  style: AppTheme.labelLg
                      .copyWith(color: AppTheme.secondary)),
              const SizedBox(height: AppTheme.spaceSm),
              Wrap(
                spacing: AppTheme.spaceSm,
                children: [
                  for (final addr in profile!.savedAddresses)
                    GestureDetector(
                      onTap: () {
                        labelCtrl.text   = addr.label;
                        addressCtrl.text = addr.address;
                      },
                      child: Chip(
                        label: Text(addr.label),
                        avatar: const Icon(
                            Icons.location_on_rounded, size: 16),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceLg),
            ],

            // Label field
            TextFormField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                labelText: 'Label (e.g. Home, Work)',
                prefixIcon: Icon(Icons.label_outline_rounded, size: 20),
              ),
            ),
            const SizedBox(height: AppTheme.spaceMd),

            // Address field
            TextFormField(
              controller: addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Full address',
                prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),

            // Save button
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  final label   = labelCtrl.text.trim();
                  final address = addressCtrl.text.trim();
                  if (address.isEmpty) return;

                  // Update checkout state
                  ref.read(_checkoutProvider.notifier)
                      .setAddress(label.isEmpty ? 'Home' : label, address);

                  // Save to Firestore so it persists
                  final uid = ref.read(currentUidProvider);
                  if (uid != null) {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .update({
                      'savedAddresses': FieldValue.arrayUnion([{
                        'id':      DateTime.now().millisecondsSinceEpoch.toString(),
                        'label':   label.isEmpty ? 'Home' : label,
                        'address': address,
                      }])
                    });
                  }

                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Use this address'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Payment section ────────────────────────────────────────────────────────────
class _PaymentSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_checkoutProvider).paymentMethod;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Payment Method',
            style: AppTheme.titleMd.copyWith(color: AppTheme.onSurface)),
        const SizedBox(height: AppTheme.spaceMd),
        _PayOption(
          icon: Icons.phone_iphone_rounded,
          iconBg: AppTheme.onSurface,
          iconColor: AppTheme.background,
          title: 'Apple Pay',
          subtitle: null,
          isSelected: selected == _PaymentMethod.applePay,
          onTap: () => ref.read(_checkoutProvider.notifier)
              .setPayment(_PaymentMethod.applePay),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        _PayOption(
          icon: Icons.credit_card_rounded,
          iconBg: AppTheme.secondaryContainer,
          iconColor: AppTheme.secondary,
          title: 'Mastercard',
          subtitle: '•••• 4242',
          isSelected: selected == _PaymentMethod.card,
          onTap: () => ref.read(_checkoutProvider.notifier)
              .setPayment(_PaymentMethod.card),
        ),
      ],
    );
  }
}

class _PayOption extends StatelessWidget {
  final IconData icon;
  final Color iconBg, iconColor;
  final String title;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback onTap;
  const _PayOption({
    required this.icon, required this.iconBg,
    required this.iconColor, required this.title,
    required this.subtitle, required this.isSelected,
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
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius:
                      BorderRadius.circular(AppTheme.radiusMd)),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: AppTheme.spaceMd),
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
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.outlineVariant,
                  width: 2,
                ),
                color: isSelected ? AppTheme.primary : Colors.transparent,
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
class _SummarySection extends ConsumerWidget {
  final List<CartItem> items;
  const _SummarySection({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtotal = ref.watch(cartSubtotalProvider);
    const delivery = 0.0;
    const service  = 1.50;
    final total    = subtotal + delivery + service;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Order Summary',
            style: AppTheme.titleMd.copyWith(color: AppTheme.onSurface)),
        const SizedBox(height: AppTheme.spaceMd),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.cardSurface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            children: [
              ...items.asMap().entries.map((e) => Column(
                    children: [
                      if (e.key > 0)
                        const Divider(
                            height: 1,
                            color: AppTheme.surfaceContainerHigh),
                      _ItemRow(item: e.value),
                    ],
                  )),
              const Divider(height: 1, color: AppTheme.surfaceContainerHigh),
              Padding(
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                child: Column(
                  children: [
                    _TotalRow('Subtotal',
                        '\$${subtotal.toStringAsFixed(2)}',
                        AppTheme.onSurfaceVariant, AppTheme.onSurfaceVariant),
                    const SizedBox(height: AppTheme.spaceXs),
                    _TotalRow('Delivery Fee', 'Free',
                        AppTheme.onSurfaceVariant, AppTheme.tertiary),
                    const SizedBox(height: AppTheme.spaceXs),
                    _TotalRow('Service Fee',
                        '\$${service.toStringAsFixed(2)}',
                        AppTheme.onSurfaceVariant, AppTheme.onSurfaceVariant),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                          vertical: AppTheme.spaceSm),
                      child: Divider(color: AppTheme.outlineVariant),
                    ),
                    _TotalRow('Total',
                        '\$${total.toStringAsFixed(2)}',
                        AppTheme.onSurface, AppTheme.primary,
                        bold: true),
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

class _ItemRow extends StatelessWidget {
  final CartItem item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            child: item.imageUrl.isEmpty
                ? Container(width: 56, height: 56,
                    color: AppTheme.surfaceContainer,
                    child: const Icon(Icons.fastfood_rounded,
                        size: 24, color: AppTheme.secondary))
                : Image.network(item.imageUrl,
                    width: 56, height: 56, fit: BoxFit.cover),
          ),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Text('${item.quantity}× ${item.name}',
                style: AppTheme.titleMd
                    .copyWith(color: AppTheme.onSurface),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Text(item.formattedLineTotal,
              style: AppTheme.titleMd
                  .copyWith(color: AppTheme.onSurface)),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label, value;
  final Color labelColor, valueColor;
  final bool bold;
  const _TotalRow(this.label, this.value,
      this.labelColor, this.valueColor,
      {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = bold ? FontWeight.w700 : FontWeight.w400;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: AppTheme.bodyLg.copyWith(
                color: labelColor, fontWeight: style)),
        Text(value,
            style: AppTheme.bodyLg.copyWith(
                color: valueColor, fontWeight: style)),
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
        AppTheme.marginMobile, AppTheme.spaceMd,
        AppTheme.marginMobile,
        AppTheme.spaceMd + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppTheme.background,
        border: const Border(
            top: BorderSide(
                color: AppTheme.surfaceContainerHigh, width: 1)),
      ),
      child: SizedBox(
        width: double.infinity, height: 56,
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryContainer,
            foregroundColor: AppTheme.onPrimary,
            shape: const StadiumBorder(),
            elevation: 0,
          ),
          child: isLoading
              ? const SizedBox(width: 22, height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: AppTheme.onPrimary))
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

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd, vertical: AppTheme.spaceSm),
      decoration: BoxDecoration(
        color: AppTheme.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline_rounded,
            color: AppTheme.error, size: 18),
        const SizedBox(width: AppTheme.spaceSm),
        Expanded(child: Text(message,
            style: AppTheme.bodyMd
                .copyWith(color: AppTheme.onErrorContainer))),
      ]),
    );
  }
}

class _AmbientBlobs extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(children: [
        Positioned(
          top: MediaQuery.of(context).size.height * 0.08, right: -40,
          child: Container(width: 200, height: 200,
              decoration: BoxDecoration(shape: BoxShape.circle,
                  color: AppTheme.primary.withAlpha(13))),
        ),
        Positioned(
          bottom: MediaQuery.of(context).size.height * 0.18, left: -60,
          child: Container(width: 240, height: 240,
              decoration: BoxDecoration(shape: BoxShape.circle,
                  color: AppTheme.tertiary.withAlpha(13))),
        ),
      ]),
    );
  }
}