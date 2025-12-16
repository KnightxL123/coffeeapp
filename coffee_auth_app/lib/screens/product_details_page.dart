import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/coffee.dart';
import '../widgets/app_snackbars.dart';
import 'login_screen.dart';

class ProductDetailsPage extends StatefulWidget {
  final Coffee coffee;
  final void Function(Coffee coffee, int quantity, {String? size, double? sizePrice}) onAddToCart;
  final String? heroTag;

  const ProductDetailsPage({
    super.key,
    required this.coffee,
    required this.onAddToCart,
    this.heroTag,
  });

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  int _quantity = 1;
  bool _isFavorite = false;
  String _selectedSize = 'M'; // Default to Medium

  void _increment() {
    setState(() {
      _quantity++;
    });
  }

  void _decrement() {
    if (_quantity <= 1) return;
    setState(() {
      _quantity--;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadFavoriteState();
  }

  Future<void> _loadFavoriteState() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final itemId = widget.coffee.id;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('favorites')
          .where('userId', isEqualTo: user.uid)
          .where('itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      if (!mounted) return;
      setState(() {
        _isFavorite = snapshot.docs.isNotEmpty;
      });
    } catch (_) {
      // ignore load error; toggle will show error if needed
    }
  }

  Future<void> _toggleFavorite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.info('You must be logged in to use favorites.'),
      );
      return;
    }

    final itemId = widget.coffee.id;

    try {
      if (_isFavorite) {
        final snapshot = await FirebaseFirestore.instance
            .collection('favorites')
            .where('userId', isEqualTo: user.uid)
            .where('itemId', isEqualTo: itemId)
            .get();
        for (final doc in snapshot.docs) {
          await doc.reference.delete();
        }
        if (!mounted) return;
        setState(() {
          _isFavorite = false;
        });
      } else {
        await FirebaseFirestore.instance.collection('favorites').add({
          'userId': user.uid,
          'itemId': itemId,
          'itemName': widget.coffee.name,
          'itemPrice': widget.coffee.price,
          'imageUrl': widget.coffee.imageUrl,
          'timestamp': DateTime.now(),
        });
        if (!mounted) return;
        setState(() {
          _isFavorite = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Could not update favorites. Please try again.'),
      );
    }
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          color: Colors.brown.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          icon,
          size: 18,
          color: Colors.brown.shade700,
        ),
      ),
    );
  }

  Widget _buildSizeSelector(Coffee coffee) {
    final sizes = coffee.availableSizes;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Size',
          style: TextStyle(
            fontSize: 16,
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
                onTap: () {
                  setState(() {
                    _selectedSize = size.label;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.only(right: size.label != 'L' ? 12 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.brown.shade600 : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? Colors.brown.shade600 : Colors.brown.shade200,
                      width: 2,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Colors.brown.shade200,
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      Text(
                        size.label,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : Colors.brown.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${size.mlVolume}ml',
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? Colors.white70 : Colors.brown.shade400,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₱${size.price.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 16,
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
      ],
    );
  }

  Widget _buildProductImage(Coffee coffee) {
    final imageWidget = Container(
      height: 260,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF5EDE4),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.brown.shade200.withOpacity(0.5),
            offset: const Offset(0, 8),
            blurRadius: 20,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: coffee.imageUrl.isNotEmpty
            ? Image.network(
                coffee.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
              )
            : _buildImagePlaceholder(),
      ),
    );

    // Wrap in Hero if heroTag is provided
    if (widget.heroTag != null) {
      return Hero(
        tag: widget.heroTag!,
        child: imageWidget,
      );
    }
    return imageWidget;
  }

  Widget _buildImagePlaceholder() {
    return Center(
      child: Icon(
        Icons.local_cafe,
        size: 80,
        color: Colors.brown.shade300,
      ),
    );
  }

  Widget _buildReviewsSection() {
    final productId = widget.coffee.id;
    final stream = FirebaseFirestore.instance
        .collection('reviews')
        .where('productId', isEqualTo: productId)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Text(
            'Failed to load reviews.',
            style: TextStyle(fontSize: 14, color: Colors.black54),
          );
        }

        final docs = snapshot.data?.docs.toList() ?? [];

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

        double totalRating = 0;
        for (final doc in docs) {
          final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
          final rating = (data['rating'] as num?)?.toDouble() ?? 0.0;
          totalRating += rating;
        }
        final count = docs.length;
        final average = count == 0 ? 0.0 : totalRating / count;

        Widget buildStars(double value, {double size = 18}) {
          final filled = value.round();
          return Row(
            children: List.generate(5, (index) {
              return Icon(
                index < filled ? Icons.star : Icons.star_border,
                size: size,
                color: Colors.amber,
              );
            }),
          );
        }

        if (docs.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      buildStars(0),
                      const SizedBox(width: 8),
                      const Text(
                        '0.0 (0 reviews)',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: _openReviewSheet,
                    icon: const Icon(Icons.rate_review, color: Colors.brown),
                    label: const Text('Write a review'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'No reviews yet.',
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    buildStars(average),
                    const SizedBox(width: 8),
                    Text(
                      '${average.toStringAsFixed(1)} ($count reviews)',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: _openReviewSheet,
                  icon: const Icon(Icons.rate_review, color: Colors.brown),
                  label: const Text('Write a review'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...docs.map((doc) {
              final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
              final userName = data['userName'] as String? ?? 'Anonymous';
              final rating = (data['rating'] as num?)?.toDouble() ?? 0.0;
              final reviewText = data['reviewText'] as String? ?? '';
              final ts = data['timestamp'];
              DateTime dateTime = DateTime.now();
              if (ts is Timestamp) {
                dateTime = ts.toDate();
              }
              String two(int n) => n.toString().padLeft(2, '0');
              final formattedDate =
                  '${dateTime.year}-${two(dateTime.month)}-${two(dateTime.day)}';

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 2,
                color: const Color(0xFFFFF8F0),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      buildStars(rating, size: 16),
                      const SizedBox(height: 6),
                      Text(
                        reviewText,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  }

  Future<void> _openReviewSheet() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.info('You must be logged in to write a review.'),
      );
      return;
    }

    final productId = widget.coffee.id;
    final controller = TextEditingController();
    int selectedRating = 0;

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Text(
                    'Write a Review',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(5, (index) {
                      final starIndex = index + 1;
                      final isSelected = starIndex <= selectedRating;
                      return GestureDetector(
                        onTap: () {
                          setModalState(() {
                            selectedRating = starIndex;
                          });
                        },
                        child: AnimatedScale(
                          scale: isSelected ? 1.2 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: Icon(
                            Icons.star,
                            size: 32,
                            color: isSelected
                                ? Colors.amber
                                : Colors.grey[400],
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Share your thoughts about this coffee...',
                      filled: true,
                      fillColor: Colors.brown.shade50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (selectedRating == 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            AppSnackBars.info(
                              'Please select a star rating first.',
                            ),
                          );
                          return;
                        }
                        final text = controller.text.trim();
                        if (text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            AppSnackBars.info(
                              'Please enter a review message.',
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).pop({
                          'rating': selectedRating,
                          'reviewText': text,
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.brown[400],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text('Submit Review'),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );

    if (result == null) return;

    final rating = result['rating'] as int;
    final reviewText = result['reviewText'] as String;

    try {
      await FirebaseFirestore.instance.collection('reviews').add({
        'productId': productId,
        'userId': user.uid,
        'userName': user.displayName ?? user.email ?? 'Anonymous',
        'rating': rating,
        'reviewText': reviewText,
        'timestamp': DateTime.now(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.success('Review submitted.'),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Failed to submit review. Please try again.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final coffee = widget.coffee;
    final user = FirebaseAuth.instance.currentUser;
    final isLoggedIn = user != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(coffee.name),
        centerTitle: true,
        actions: [
          IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                key: ValueKey<bool>(_isFavorite),
              ),
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      bottomSheet: null,
      body: Container(
        color: const Color(0xFFF5F0EB),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProductImage(coffee),
                const SizedBox(height: 24),
                Text(
                  coffee.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  coffee.description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                // Size Selection
                _buildSizeSelector(coffee),
                const SizedBox(height: 20),
                // Price based on selected size
                Row(
                  children: [
                    Text(
                      '₱${coffee.getPriceForSize(_selectedSize).toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.brown.shade700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.brown.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _selectedSize == 'S' ? 'Small 240ml' : _selectedSize == 'M' ? 'Medium 360ml' : 'Large 480ml',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.brown.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Quantity',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      children: [
                        _buildCircleButton(
                          icon: Icons.remove,
                          onTap: _decrement,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                          ),
                          child: Text(
                            '$_quantity',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        _buildCircleButton(
                          icon: Icons.add,
                          onTap: _increment,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildReviewsSection(),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: !coffee.isAvailable
                        ? null
                        : () {
                            if (!isLoggedIn) {
                              // Navigate to login instead of adding to cart
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const LoginScreen()),
                              );
                              return;
                            }
                            widget.onAddToCart(
                              coffee,
                              _quantity,
                              size: _selectedSize,
                              sizePrice: coffee.getPriceForSize(_selectedSize),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              AppSnackBars.success(
                                '$_quantity × ${coffee.name} ($_selectedSize) added to cart',
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: coffee.isAvailable
                          ? Colors.brown[400]
                          : Colors.grey[400],
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey[400],
                      disabledForegroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      !coffee.isAvailable
                          ? 'Sold Out'
                          : (isLoggedIn ? 'Add to Cart' : 'Login to Order'),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
