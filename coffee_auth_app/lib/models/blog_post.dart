import 'package:cloud_firestore/cloud_firestore.dart';

class BlogPost {
  final String id;
  final String title;
  final String subtitle;
  final String content;
  final String category;
  final String imageUrl;
  final String? productId;
  final String author;
  final DateTime publishedAt;
  final bool isFeatured;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime? updatedAt;

  BlogPost({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.content,
    required this.category,
    required this.imageUrl,
    this.productId,
    required this.author,
    required this.publishedAt,
    required this.isFeatured,
    required this.isPublished,
    required this.createdAt,
    this.updatedAt,
  });

  factory BlogPost.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return BlogPost(
      id: doc.id,
      title: data['title'] as String? ?? '',
      subtitle: data['subtitle'] as String? ?? '',
      content: data['content'] as String? ?? '',
      category: data['category'] as String? ?? 'Coffee',
      imageUrl: data['imageUrl'] as String? ?? '',
      productId: data['productId'] as String?,
      author: data['author'] as String? ?? '403Cafe Team',
      publishedAt: (data['publishedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isFeatured: data['isFeatured'] as bool? ?? false,
      isPublished: data['isPublished'] as bool? ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'subtitle': subtitle,
      'content': content,
      'category': category,
      'imageUrl': imageUrl,
      'productId': productId,
      'author': author,
      'publishedAt': Timestamp.fromDate(publishedAt),
      'isFeatured': isFeatured,
      'isPublished': isPublished,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  BlogPost copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? content,
    String? category,
    String? imageUrl,
    String? productId,
    String? author,
    DateTime? publishedAt,
    bool? isFeatured,
    bool? isPublished,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BlogPost(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      content: content ?? this.content,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      productId: productId ?? this.productId,
      author: author ?? this.author,
      publishedAt: publishedAt ?? this.publishedAt,
      isFeatured: isFeatured ?? this.isFeatured,
      isPublished: isPublished ?? this.isPublished,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static const List<String> categories = ['Coffee', 'Tea', 'Dessert', 'Tips'];
}
