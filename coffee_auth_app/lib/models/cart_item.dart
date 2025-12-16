import 'coffee.dart';

class CartItem {
  final Coffee coffee;
  final String size;
  final double price;
  int quantity;

  CartItem({
    required this.coffee,
    required this.size,
    required this.price,
    this.quantity = 1,
  });

  // Unique key for cart grouping (same coffee + same size = same item)
  String get cartKey => '${coffee.id}_$size';

  double get totalPrice => price * quantity;

  // Create from coffee with default size
  factory CartItem.fromCoffee(Coffee coffee, {String size = 'M', int quantity = 1}) {
    return CartItem(
      coffee: coffee,
      size: size,
      price: coffee.getPriceForSize(size),
      quantity: quantity,
    );
  }

  // Create with specific price (when size price is known)
  factory CartItem.withPrice(Coffee coffee, String size, double price, {int quantity = 1}) {
    return CartItem(
      coffee: coffee,
      size: size,
      price: price,
      quantity: quantity,
    );
  }

  String get sizeDisplayName {
    switch (size) {
      case 'S':
        return 'Small';
      case 'M':
        return 'Medium';
      case 'L':
        return 'Large';
      default:
        return size;
    }
  }
}
