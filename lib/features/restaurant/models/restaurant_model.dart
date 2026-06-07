import 'package:cloud_firestore/cloud_firestore.dart';

class RestaurantModel {
  final String id;
  final String name;
  final String imageUrl;
  final double rating;
  final String deliveryTime;
  final String priceRange;
  final String category;
  final bool freeDelivery;
  final bool isOpen;

  const RestaurantModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.rating,
    required this.deliveryTime,
    required this.priceRange,
    required this.category,
    this.freeDelivery = false,
    this.isOpen = true,
  });

  factory RestaurantModel.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return RestaurantModel(
      id:           doc.id,
      name:         d['name']         as String? ?? '',
      imageUrl:     d['imageUrl']     as String? ?? '',
      rating:       (d['rating']      as num?)?.toDouble() ?? 0.0,
      deliveryTime: d['deliveryTime'] as String? ?? '20-30 min',
      priceRange:   d['priceRange']   as String? ?? '\$\$',
      category:     d['category']     as String? ?? '',
      freeDelivery: d['freeDelivery'] as bool?   ?? false,
      isOpen:       d['isOpen']       as bool?   ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'name':         name,
    'imageUrl':     imageUrl,
    'rating':       rating,
    'deliveryTime': deliveryTime,
    'priceRange':   priceRange,
    'category':     category,
    'freeDelivery': freeDelivery,
    'isOpen':       isOpen,
  };
}