import 'package:cloud_firestore/cloud_firestore.dart';

class Coffee {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final String imageUrl;

  const Coffee({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.imageUrl,
  });

  factory Coffee.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Coffee(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      category: data['category'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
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
    );
  }
}
