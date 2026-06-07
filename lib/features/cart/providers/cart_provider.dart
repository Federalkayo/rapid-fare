import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cart_item_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Cart notifier — all cart logic lives here, no Firebase needed
// ─────────────────────────────────────────────────────────────────────────────
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  // ── Write operations ───────────────────────────────────────────────────────

  /// Adds an item. If the same foodId already exists, increments quantity.
  void addItem(CartItem item) {
    final index = state.indexWhere((i) => i.foodId == item.foodId);
    if (index >= 0) {
      // Already in cart — bump quantity
      final updated = state[index].copyWith(
        quantity: state[index].quantity + item.quantity,
      );
      state = [
        ...state.sublist(0, index),
        updated,
        ...state.sublist(index + 1),
      ];
    } else {
      state = [...state, item];
    }
  }

  /// Decrements quantity by 1. Removes the item when quantity reaches 0.
  void decrementItem(String foodId) {
    final index = state.indexWhere((i) => i.foodId == foodId);
    if (index < 0) return;
    final current = state[index];
    if (current.quantity <= 1) {
      removeItem(foodId);
    } else {
      final updated = current.copyWith(quantity: current.quantity - 1);
      state = [
        ...state.sublist(0, index),
        updated,
        ...state.sublist(index + 1),
      ];
    }
  }

  /// Removes an item entirely regardless of quantity.
  void removeItem(String foodId) {
    state = state.where((i) => i.foodId != foodId).toList();
  }

  /// Sets an exact quantity. Removes if qty ≤ 0.
  void setQuantity(String foodId, int qty) {
    if (qty <= 0) {
      removeItem(foodId);
      return;
    }
    final index = state.indexWhere((i) => i.foodId == foodId);
    if (index < 0) return;
    final updated = state[index].copyWith(quantity: qty);
    state = [
      ...state.sublist(0, index),
      updated,
      ...state.sublist(index + 1),
    ];
  }

  /// Wipes the cart — call after a successful order is placed.
  void clearCart() => state = [];

  // ── Read helpers ───────────────────────────────────────────────────────────

  /// Sum of all item line totals.
  double get subtotal =>
      state.fold(0.0, (sum, item) => sum + item.lineTotal);

  /// Total item count (sum of quantities).
  int get totalItems =>
      state.fold(0, (sum, item) => sum + item.quantity);
}

// ── Providers ──────────────────────────────────────────────────────────────────

/// The main cart state — list of CartItems.
final cartProvider =
    StateNotifierProvider<CartNotifier, List<CartItem>>(
  (ref) => CartNotifier(),
);

/// Total number of items in the cart (shows on the nav badge).
final cartItemCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider.notifier).totalItems;
});

/// Cart subtotal as a double.
final cartSubtotalProvider = Provider<double>((ref) {
  return ref.watch(cartProvider.notifier).subtotal;
});

/// Formatted subtotal string: "$48.50"
final cartSubtotalStringProvider = Provider<String>((ref) {
  final sub = ref.watch(cartSubtotalProvider);
  return '\$${sub.toStringAsFixed(2)}';
});

/// True when the cart has at least one item.
final cartIsNotEmptyProvider = Provider<bool>((ref) {
  return ref.watch(cartProvider).isNotEmpty;
});