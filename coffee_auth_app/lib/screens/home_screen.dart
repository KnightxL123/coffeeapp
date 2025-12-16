import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../models/coffee.dart';
import '../models/cart_item.dart';
import '../widgets/skeleton_loaders.dart';
import '../widgets/app_snackbars.dart';
import 'login_screen.dart';
import 'product_details_page.dart';
import 'profile_screen.dart';
import 'cart_page.dart';
import 'order_history_page.dart';
import 'favorites_page.dart';
import 'blog_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Coffee> _allCoffees = [];
  bool _isLoadingCoffees = true;
  String? _coffeesError;

  final List<CartItem> _cartItems = [];
  int _selectedIndex = 0;

  final List<String> _categories = ['All', 'Coffee', 'Pastry', 'Tea', 'Combos'];
  String _selectedCategory = 'All';
  String _searchQuery = '';

  final Set<String> _favoriteItemIds = <String>{};

  late final PageController _bannerController;
  int _currentBannerIndex = 0;
  Timer? _bannerTimer;

  StreamSubscription<QuerySnapshot>? _coffeesSubscription;

  @override
  void initState() {
    super.initState();
    _bannerController = PageController(viewportFraction: 0.9);
    _startBannerAutoScroll();
    _loadFavorites();
    _subscribeToCoffees();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    _coffeesSubscription?.cancel();
    super.dispose();
  }

  void _subscribeToCoffees() {
    _coffeesSubscription = FirebaseFirestore.instance
        .collection('coffees')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .listen(
      (snapshot) {
        final coffees = snapshot.docs
            .map((doc) => Coffee.fromFirestore(doc))
            .toList();
        if (!mounted) return;
        setState(() {
          _allCoffees = coffees;
          _isLoadingCoffees = false;
          _coffeesError = null;
        });
      },
      onError: (e) {
        debugPrint('Error loading coffees: $e');
        if (!mounted) return;
        setState(() {
          _isLoadingCoffees = false;
          _coffeesError = 'Failed to load menu. Please try again.';
        });
      },
    );
  }

  Future<void> _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  List<Coffee> get _featuredItems => _allCoffees
      .where((coffee) => coffee.category == 'Coffee' || coffee.category == 'Combos')
      .toList();

  void _startBannerAutoScroll() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!_bannerController.hasClients) return;
      final itemCount = _featuredItems.length;
      if (itemCount == 0) return;
      final nextPage = (_currentBannerIndex + 1) % itemCount;
      _bannerController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadFavorites() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('favorites')
          .where('userId', isEqualTo: user.uid)
          .get();

      final ids = snapshot.docs
          .map((doc) => doc.data()['itemId'] as String?)
          .whereType<String>()
          .toSet();

      if (!mounted) return;
      setState(() {
        _favoriteItemIds
          ..clear()
          ..addAll(ids);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Could not load favorites.'),
      );
    }
  }

  Future<void> _toggleFavorite(Coffee coffee) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.info('You must be logged in to use favorites.'),
      );
      return;
    }

    final itemId = coffee.id;
    final isFavorite = _favoriteItemIds.contains(itemId);

    try {
      if (isFavorite) {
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
          _favoriteItemIds.remove(itemId);
        });
      } else {
        await FirebaseFirestore.instance.collection('favorites').add({
          'userId': user.uid,
          'itemId': itemId,
          'itemName': coffee.name,
          'itemPrice': coffee.price,
          'imageUrl': coffee.imageUrl,
          'timestamp': DateTime.now(),
        });
        if (!mounted) return;
        setState(() {
          _favoriteItemIds.add(itemId);
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Could not update favorites. Please try again.'),
      );
    }
  }

  List<Coffee> _getFilteredCoffees() {
    return _allCoffees.where((coffee) {
      final matchesCategory =
          _selectedCategory == 'All' || coffee.category == _selectedCategory;
      final query = _searchQuery.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          coffee.name.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  Widget _buildSearchBar() {
    return TextField(
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Search coffee',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.brown.shade50,
        contentPadding:
            const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: Colors.brown.shade100),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: Colors.brown.shade400),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((category) {
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  _selectedCategory = category;
                });
              },
              selectedColor: Colors.brown[400],
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.brown[800],
              ),
              backgroundColor: Colors.brown.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _addToCart(Coffee coffee) {
    _addMultipleToCart(coffee, 1);
  }

  void _addMultipleToCart(Coffee coffee, int quantity, {String? size, double? sizePrice}) {
    if (quantity <= 0) return;

    // Block unavailable items
    if (!coffee.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.info('This item is currently unavailable.'),
      );
      return;
    }

    // Block ordering for guests
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.info('Please log in to order.'),
      );
      return;
    }

    final selectedSize = size ?? 'M';
    final price = sizePrice ?? coffee.getPriceForSize(selectedSize);
    final cartKey = '${coffee.id}_$selectedSize';

    setState(() {
      // Check if item with same size already exists in cart
      final existingIndex = _cartItems.indexWhere((item) => item.cartKey == cartKey);
      if (existingIndex >= 0) {
        _cartItems[existingIndex].quantity += quantity;
      } else {
        _cartItems.add(CartItem.withPrice(coffee, selectedSize, price, quantity: quantity));
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      AppSnackBars.success('Added $quantity × ${coffee.name} ($selectedSize) to cart'),
    );
  }

  void _openCart() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CartPage(
          cartItems: _cartItems,
          onCartUpdated: () {
            setState(() {});
          },
        ),
      ),
    );
  }

  void _openDetails(Coffee coffee) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => ProductDetailsPage(
          coffee: coffee,
          onAddToCart: _addMultipleToCart,
          heroTag: 'coffee-image-${coffee.id}',
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });

    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const OrderHistoryPage()),
      );
    } else if (index == 2) {
      _openCart();
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const BlogPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isLoggedIn = user != null;
    final filteredCoffees = _getFilteredCoffees();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      appBar: AppBar(
        title: const Text('403Cafe'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.heart, size: 20),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FavoritesPage(onAddToCart: _addMultipleToCart),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.user, size: 20),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            },
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(LucideIcons.shopping_cart, size: 20),
                onPressed: _openCart,
              ),
              if (_cartItems.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${_cartItems.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Guest LOGIN TO ORDER bar (pill style)
          if (!isLoggedIn)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                  );
                },
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.brown.shade700,
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.shade900.withOpacity(0.08),
                        offset: const Offset(0, 2),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'LOGIN TO ORDER',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.brown.shade800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Bottom navigation bar
          Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.brown.shade900.withOpacity(0.12),
                  offset: const Offset(0, -4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: BottomNavigationBar(
                currentIndex: _selectedIndex,
                onTap: _onBottomNavTap,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home_filled),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.receipt_long),
                    label: 'Orders',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.shopping_cart),
                    label: 'Cart',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.article),
                    label: 'Blog',
                  ),
                ],
              ),
            ),
          ),
        ],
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
          child: CustomScrollView(
            slivers: [
              // Greeting + Featured banner (scrolls away)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (user != null && (user.displayName?.isNotEmpty ?? false))
                        Text(
                          'Good day, ${user.displayName!}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.brown.shade50,
                              ) ??
                              TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.brown.shade50,
                              ),
                        ),
                      if (user != null && (user.displayName?.isNotEmpty ?? false))
                        const SizedBox(height: 12),
                      _buildFeaturedBanner(),
                    ],
                  ),
                ),
              ),

              // Pinned search bar + category chips (sticky header)
              SliverPersistentHeader(
                pinned: true,
                delegate: _SearchBarHeaderDelegate(
                  child: Container(
                    color: const Color(0xFFF5F0EB),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSearchBar(),
                        const SizedBox(height: 8),
                        _buildCategoryChips(),
                      ],
                    ),
                  ),
                  height: 132,
                ),
              ),

              // "Coffee Menu" title
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: const Text(
                    'Coffee Menu',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              // Product grid / loading / error / empty state
              if (_isLoadingCoffees)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      height: 400,
                      child: _buildProductGridSkeleton(),
                    ),
                  ),
                )
              else if (_coffeesError != null)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 300,
                    child: _buildErrorState(),
                  ),
                )
              else if (filteredCoffees.isEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 300,
                    child: _buildEmptyProductsState(),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.68,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final coffee = filteredCoffees[index];
                        return _buildCoffeeCard(coffee);
                      },
                      childCount: filteredCoffees.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductGridSkeleton() {
    return GridView.builder(
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, index) => SkeletonLoaders.productCard(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.brown[300],
          ),
          const SizedBox(height: 16),
          Text(
            _coffeesError ?? 'Something went wrong',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _isLoadingCoffees = true;
                _coffeesError = null;
              });
              _coffeesSubscription?.cancel();
              _subscribeToCoffees();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown[400],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyProductsState() {
    final hasProducts = _allCoffees.isNotEmpty;
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasProducts ? Icons.search_off : Icons.coffee_outlined,
            size: 64,
            color: Colors.brown[300],
          ),
          const SizedBox(height: 16),
          Text(
            hasProducts ? 'No items match your search' : 'No products available',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasProducts
                ? 'Try a different search term or category.'
                : 'Check back soon for our delicious menu!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedBanner() {
    final items = _featuredItems;
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        SizedBox(
          height: 240,
          child: PageView.builder(
            controller: _bannerController,
            onPageChanged: (index) {
              setState(() {
                _currentBannerIndex = index;
              });
            },
            itemCount: items.length,
            itemBuilder: (context, index) {
              final coffee = items[index];
              return AnimatedBuilder(
                animation: _bannerController,
                builder: (context, child) {
                  double scale = 1.0;
                  if (_bannerController.position.haveDimensions) {
                    final page = _bannerController.page ?? 0;
                    scale = (1 - (index - page).abs() * 0.15).clamp(0.85, 1.0);
                  }
                  return Transform.scale(
                    scale: scale,
                    child: _buildBannerCard(
                      coffee: coffee,
                      onTap: () => _openDetails(coffee),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _buildPageIndicator(items.length),
      ],
    );
  }

  Widget _buildPageIndicator(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final isActive = index == _currentBannerIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? Colors.brown.shade600 : Colors.brown.shade200,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  Widget _buildBannerCard({
    required Coffee coffee,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              Colors.brown.shade600,
              Colors.brown.shade400,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.brown.shade900.withOpacity(0.3),
              offset: const Offset(0, 8),
              blurRadius: 16,
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      coffee.category,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    coffee.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Flexible(
                    child: Text(
                      coffee.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (onTap != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        '\$${coffee.price.toStringAsFixed(2)} • View',
                        style: TextStyle(
                          color: Colors.brown.shade700,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.25),
                    Colors.white.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: coffee.imageUrl.isNotEmpty
                    ? Image.network(
                        coffee.imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => _buildPlaceholderIcon(90),
                      )
                    : _buildPlaceholderIcon(90),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderIcon(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        Icons.local_cafe,
        color: Colors.white.withOpacity(0.7),
        size: size * 0.5,
      ),
    );
  }

  Widget _buildCoffeeCard(Coffee coffee) {
    final isFavorite = _favoriteItemIds.contains(coffee.id);
    final heroTag = 'coffee-image-${coffee.id}';
    final isAvailable = coffee.isAvailable;

    return GestureDetector(
      onTap: () => _openDetails(coffee),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.95, end: 1.0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        builder: (context, scale, child) {
          return Transform.scale(scale: scale, child: child);
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.brown.shade200.withOpacity(0.4),
                offset: const Offset(0, 4),
                blurRadius: 12,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image with Hero
              Expanded(
                flex: 3,
                child: Stack(
                  children: [
                    Hero(
                      tag: heroTag,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          color: const Color(0xFFF5EDE4),
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          child: coffee.imageUrl.isNotEmpty
                              ? Image.network(
                                  coffee.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _buildCardPlaceholder(),
                                )
                              : _buildCardPlaceholder(),
                        ),
                      ),
                    ),
                    // Sold Out overlay
                    if (!isAvailable)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                            color: Colors.black.withOpacity(0.5),
                          ),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.red.shade700,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'SOLD OUT',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Favorite button
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _toggleFavorite(coffee),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(scale: animation, child: child),
                            child: Icon(
                              isFavorite ? Icons.favorite : Icons.favorite_border,
                              key: ValueKey<bool>(isFavorite),
                              color: isFavorite ? Colors.red.shade400 : Colors.grey.shade400,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Content
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        coffee.name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.brown.shade800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Expanded(
                        child: Text(
                          coffee.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '\$${coffee.price.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.brown.shade700,
                            ),
                          ),
                          GestureDetector(
                            onTap: isAvailable ? () => _addToCart(coffee) : null,
                            child: Container(
                              height: 30,
                              width: 30,
                              decoration: BoxDecoration(
                                color: isAvailable
                                    ? Colors.brown.shade600
                                    : Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Icon(
                                isAvailable ? Icons.add : Icons.block,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardPlaceholder() {
    return Center(
      child: Icon(
        Icons.local_cafe,
        size: 40,
        color: Colors.brown.shade300,
      ),
    );
  }
}

/// Delegate for the pinned search bar header
class _SearchBarHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _SearchBarHeaderDelegate({
    required this.child,
    this.height = 100,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _SearchBarHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}
