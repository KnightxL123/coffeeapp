import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/coffee.dart';
import '../widgets/app_snackbars.dart';
import 'product_details_page.dart';

class FavoritesPage extends StatelessWidget {
  final void Function(Coffee coffee, int quantity, {String? size, double? sizePrice}) onAddToCart;

  const FavoritesPage({super.key, required this.onAddToCart});

  Widget _buildMessageCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32.0),
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.brown.shade900.withOpacity(0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 56,
            color: Colors.brown[400],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.brown.shade900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: Colors.brown.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteItemCard(
    BuildContext context, {
    required String name,
    required String priceText,
    required String imageUrl,
    required VoidCallback onRemove,
    required VoidCallback onTap,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.brown.shade900.withOpacity(0.12),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFFF5EDE4),
                    Colors.brown.shade50,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.brown.shade100.withOpacity(0.5),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Icon(
                            Icons.local_cafe,
                            color: Colors.brown.shade300,
                            size: 28,
                          ),
                        ),
                      )
                    : Center(
                        child: Icon(
                          Icons.local_cafe,
                          color: Colors.brown.shade300,
                          size: 28,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.brown.shade900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    priceText,
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.brown.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.favorite,
                color: Colors.brown[400],
              ),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    ),
    );
  }

  void _showActionSheet(BuildContext context, Coffee coffee) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _FavoriteActionSheet(
        coffee: coffee,
        onAddToCart: onAddToCart,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Favorites'),
          centerTitle: true,
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.brown.shade700,
                Colors.brown.shade400,
                const Color(0xFFF5F0EB),
              ],
              stops: const [0.0, 0.3, 0.6],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: _buildMessageCard(
                context: context,
                icon: Icons.favorite_border,
                title: 'Login to see your favorites',
                subtitle: 'Sign in to keep track of coffees you love.',
              ),
            ),
          ),
        ),
      );
    }

    final stream = FirebaseFirestore.instance
        .collection('favorites')
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.brown.shade700,
              Colors.brown.shade400,
              const Color(0xFFF5F0EB),
            ],
            stops: const [0.0, 0.3, 0.6],
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    AppSnackBars.error(
                      'Failed to load favorites. Please try again.',
                    ),
                  );
                });
                return const Center(child: Text('Unable to load favorites.'));
              }

              final docs = snapshot.data?.docs.toList() ?? [];

              // Sort by timestamp descending on the client to avoid index issues.
              docs.sort((a, b) {
                final aData = (a.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
                final bData = (b.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
                final aTime = aData['timestamp'];
                final bTime = bData['timestamp'];
                if (aTime is Timestamp && bTime is Timestamp) {
                  return bTime.compareTo(aTime);
                }
                return 0;
              });

              if (docs.isEmpty) {
                return Center(
                  child: _buildMessageCard(
                    context: context,
                    icon: Icons.favorite_border,
                    title: 'No favorites yet',
                    subtitle: 'Tap the heart on a coffee to add it here.',
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16.0),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
                  final name = data['itemName'] as String? ?? '';
                  final imageUrl = data['imageUrl'] as String? ?? '';
                  final itemId = data['itemId'] as String? ?? '';

                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('coffees').doc(itemId).get(),
                    builder: (context, coffeeSnapshot) {
                      String priceText = 'Loading...';
                      Coffee? coffee;

                      if (coffeeSnapshot.hasData && coffeeSnapshot.data!.exists) {
                        coffee = Coffee.fromFirestore(coffeeSnapshot.data!);
                        final smallPrice = coffee.getPriceForSize('S');
                        priceText = 'From ₱${smallPrice.toStringAsFixed(0)}';
                      } else if (coffeeSnapshot.connectionState == ConnectionState.done) {
                        priceText = 'Unavailable';
                      }

                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.96, end: 1.0),
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        builder: (context, scale, child) {
                          return Transform.scale(
                            scale: scale,
                            child: child,
                          );
                        },
                        child: _buildFavoriteItemCard(
                          context,
                          name: name,
                          priceText: priceText,
                          imageUrl: imageUrl,
                          onTap: () {
                            if (coffee != null) {
                              _showActionSheet(context, coffee);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                AppSnackBars.error('Product not available.'),
                              );
                            }
                          },
                          onRemove: () async {
                            try {
                              await doc.reference.delete();
                            } catch (_) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                AppSnackBars.error(
                                  'Could not remove favorite. Please try again.',
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FavoriteActionSheet extends StatefulWidget {
  final Coffee coffee;
  final void Function(Coffee coffee, int quantity, {String? size, double? sizePrice}) onAddToCart;

  const _FavoriteActionSheet({
    required this.coffee,
    required this.onAddToCart,
  });

  @override
  State<_FavoriteActionSheet> createState() => _FavoriteActionSheetState();
}

class _FavoriteActionSheetState extends State<_FavoriteActionSheet> {
  String _selectedSize = 'M';

  @override
  Widget build(BuildContext context) {
    final coffee = widget.coffee;
    final sizes = coffee.availableSizes;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFF8F0),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.brown.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          // Product info
          Row(
            children: [
              Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  color: Colors.brown.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: coffee.imageUrl.isNotEmpty
                      ? Image.network(coffee.imageUrl, fit: BoxFit.cover)
                      : Icon(Icons.local_cafe, color: Colors.brown.shade300),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      coffee.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.brown.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₱${coffee.getPriceForSize(_selectedSize).toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.brown.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Size selector
          Text(
            'Select Size',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.brown.shade800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: sizes.map((size) {
              final isSelected = _selectedSize == size.label;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedSize = size.label),
                  child: Container(
                    margin: EdgeInsets.only(right: size.label != 'L' ? 8 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.brown.shade600 : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? Colors.brown.shade600 : Colors.brown.shade200,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          size.label,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : Colors.brown.shade700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${size.mlVolume}ml',
                          style: TextStyle(
                            fontSize: 10,
                            color: isSelected ? Colors.white70 : Colors.brown.shade400,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₱${size.price.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : Colors.brown.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProductDetailsPage(
                          coffee: coffee,
                          onAddToCart: widget.onAddToCart,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('View Details'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.brown.shade700,
                    side: BorderSide(color: Colors.brown.shade400),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    widget.onAddToCart(
                      coffee,
                      1,
                      size: _selectedSize,
                      sizePrice: coffee.getPriceForSize(_selectedSize),
                    );
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      AppSnackBars.success(
                        '${coffee.name} ($_selectedSize) added to cart',
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Add to Cart'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
