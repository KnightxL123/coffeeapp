import 'package:cloud_firestore/cloud_firestore.dart';

class CoffeeSize {
  final String label; // S, M, L
  final String displayName; // Small, Medium, Large
  final double price;
  final int mlVolume; // 240ml, 360ml, 480ml

  const CoffeeSize({
    required this.label,
    required this.displayName,
    required this.price,
    required this.mlVolume,
  });

  factory CoffeeSize.fromMap(Map<String, dynamic> map) {
    return CoffeeSize(
      label: map['label'] as String? ?? 'M',
      displayName: map['displayName'] as String? ?? 'Medium',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      mlVolume: map['mlVolume'] as int? ?? 360,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'displayName': displayName,
      'price': price,
      'mlVolume': mlVolume,
    };
  }

  static List<CoffeeSize> defaultSizes(double basePrice) {
    return [
      CoffeeSize(label: 'S', displayName: 'Small', price: basePrice, mlVolume: 240),
      CoffeeSize(label: 'M', displayName: 'Medium', price: basePrice + 20, mlVolume: 360),
      CoffeeSize(label: 'L', displayName: 'Large', price: basePrice + 40, mlVolume: 480),
    ];
  }
}

class Coffee {
  final String id;
  final String name;
  final String description;
  final double price; // Base price (kept for backwards compatibility)
  final String category;
  final String imageUrl;
  final bool isAvailable;
  final List<CoffeeSize> sizes;

  const Coffee({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.imageUrl,
    this.isAvailable = true,
    this.sizes = const [],
  });

  // Get price for a specific size, fallback to calculated default
  double getPriceForSize(String sizeLabel) {
    final allSizes = availableSizes;
    final size = allSizes.firstWhere(
      (s) => s.label == sizeLabel,
      orElse: () => allSizes.firstWhere(
        (s) => s.label == 'M',
        orElse: () => allSizes.first,
      ),
    );
    return size.price;
  }

  // Get available sizes or default sizes if none configured
  List<CoffeeSize> get availableSizes {
    if (sizes.isNotEmpty) return sizes;
    return CoffeeSize.defaultSizes(price);
  }

  factory Coffee.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    
    // Parse sizes from Firestore
    List<CoffeeSize> sizes = [];
    if (data['sizes'] != null && data['sizes'] is List) {
      sizes = (data['sizes'] as List)
          .map((s) => CoffeeSize.fromMap(s as Map<String, dynamic>))
          .toList();
    }

    return Coffee(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      category: data['category'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      isAvailable: data['isAvailable'] as bool? ?? true,
      sizes: sizes,
    );
  }

  // Backwards-compatible constructor for hardcoded items (used as fallback/seed)
  factory Coffee.simple({
    required String name,
    required String description,
    required double price,
    required String category,
  }) {
    return Coffee(
      id: name.toLowerCase().replaceAll(' ', '_'),
      name: name,
      description: description,
      price: price,
      category: category,
      imageUrl: '',
      sizes: CoffeeSize.defaultSizes(price),
    );
  }
}
