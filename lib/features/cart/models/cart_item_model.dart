class CartItem {
  final String foodId;
  final String restaurantId;
  final String name;
  final double price;
  final String imageUrl;
  final int quantity;
  final String? customization; // e.g. "Extra cheese, No onions"

  const CartItem({
    required this.foodId,
    required this.restaurantId,
    required this.name,
    required this.price,
    required this.imageUrl,
    this.quantity = 1,
    this.customization,
  });

  /// Line total for this item
  double get lineTotal => price * quantity;

  /// Formatted unit price: 12.5 → "$12.50"
  String get formattedPrice => '\$${price.toStringAsFixed(2)}';

  /// Formatted line total
  String get formattedLineTotal => '\$${lineTotal.toStringAsFixed(2)}';

  CartItem copyWith({
    int? quantity,
    String? customization,
  }) =>
      CartItem(
        foodId:        foodId,
        restaurantId:  restaurantId,
        name:          name,
        price:         price,
        imageUrl:      imageUrl,
        quantity:      quantity      ?? this.quantity,
        customization: customization ?? this.customization,
      );

  @override
  bool operator ==(Object other) =>
      other is CartItem && other.foodId == foodId;

  @override
  int get hashCode => foodId.hashCode;
}