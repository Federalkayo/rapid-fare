import 'package:cloud_firestore/cloud_firestore.dart';

class FoodModel {
  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final bool isOrganic;
  final int calories;
  final bool isAvailable;

  const FoodModel({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    this.isOrganic = false,
    this.calories = 0,
    this.isAvailable = true,
  });

  /// Formatted price: 12.5 → "$12.50"
  String get formattedPrice => '\$${price.toStringAsFixed(2)}';

  factory FoodModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc,
      {String restaurantId = ''}) {
    final d = doc.data() ?? {};
    return FoodModel(
      id:           doc.id,
      restaurantId: d['restaurantId'] as String? ?? restaurantId,
      name:         d['name']         as String? ?? '',
      description:  d['description']  as String? ?? '',
      price:        (d['price']       as num?)?.toDouble() ?? 0.0,
      imageUrl:     d['imageUrl']     as String? ?? '',
      category:     d['category']     as String? ?? '',
      isOrganic:    d['isOrganic']    as bool?   ?? false,
      calories:     (d['calories']    as num?)?.toInt() ?? 0,
      isAvailable:  d['isAvailable']  as bool?   ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'restaurantId': restaurantId,
    'name':         name,
    'description':  description,
    'price':        price,
    'imageUrl':     imageUrl,
    'category':     category,
    'isOrganic':    isOrganic,
    'calories':     calories,
    'isAvailable':  isAvailable,
  };
}