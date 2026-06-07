import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../restaurant/models/restaurant_model.dart';
import '../../restaurant/models/food_model.dart';

// ── Category filter ────────────────────────────────────────────────────────────
final selectedCategoryProvider = StateProvider<String>((ref) => '');
final searchQueryProvider      = StateProvider<String>((ref) => '');

// ── All restaurants ────────────────────────────────────────────────────────────
// NOTE: No orderBy — avoids needing a composite Firestore index.
// Sort client-side instead.
final allRestaurantsProvider =
    StreamProvider<List<RestaurantModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('restaurants')
      .snapshots()
      .map((snap) {
    final list = snap.docs
        .map((doc) => RestaurantModel.fromDoc(doc))
        .toList();
    // Sort by rating descending, client-side
    list.sort((a, b) => b.rating.compareTo(a.rating));
    return list;
  });
});

// ── Filtered restaurants (category + search) ───────────────────────────────────
final filteredRestaurantsProvider =
    Provider<AsyncValue<List<RestaurantModel>>>((ref) {
  final all      = ref.watch(allRestaurantsProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query    = ref.watch(searchQueryProvider).toLowerCase().trim();

  return all.whenData((list) {
    return list.where((r) {
      final matchCat = category.isEmpty ||
          r.category.toLowerCase() == category.toLowerCase();
      final matchQ = query.isEmpty ||
          r.name.toLowerCase().contains(query) ||
          r.category.toLowerCase().contains(query);
      return matchCat && matchQ;
    }).toList();
  });
});

// ── Featured = first after sort ────────────────────────────────────────────────
final featuredRestaurantProvider =
    Provider<AsyncValue<RestaurantModel?>>((ref) {
  final filtered = ref.watch(filteredRestaurantsProvider);
  return filtered.whenData((l) => l.isNotEmpty ? l.first : null);
});

// ── Grid = everything after the first ─────────────────────────────────────────
final gridRestaurantsProvider =
    Provider<AsyncValue<List<RestaurantModel>>>((ref) {
  final filtered = ref.watch(filteredRestaurantsProvider);
  return filtered.whenData(
      (l) => l.length > 1 ? l.sublist(1) : []);
});

// ── Recommended meals ──────────────────────────────────────────────────────────
final recommendedMealsProvider =
    StreamProvider<List<FoodModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('recommended_meals')
      .limit(8)
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) => FoodModel.fromDoc(doc))
          .toList());
});

// ── Single restaurant by ID ────────────────────────────────────────────────────
final restaurantByIdProvider =
    StreamProvider.family<RestaurantModel?, String>((ref, id) {
  return FirebaseFirestore.instance
      .collection('restaurants')
      .doc(id)
      .snapshots()
      .map((snap) =>
          snap.exists ? RestaurantModel.fromDoc(snap) : null);
});

// ── Restaurant menu subcollection ──────────────────────────────────────────────
final restaurantMenuProvider =
    StreamProvider.family<List<FoodModel>, String>(
        (ref, restaurantId) {
  return FirebaseFirestore.instance
      .collection('restaurants')
      .doc(restaurantId)
      .collection('menu')
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) =>
              FoodModel.fromDoc(doc, restaurantId: restaurantId))
          .toList());
});