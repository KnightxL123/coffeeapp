import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../widgets/product_form_dialog.dart';
import '../widgets/coffee_hover_card.dart';

/// Neutral coffee palette constants (no red/green)
class _CoffeePalette {
  static const Color amber = Color(0xFFD7B68A);
  static const Color lightAmber = Color(0xFFF5E6D3);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color midBrown = Color(0xFF6D4C41);
  static const Color lightBrown = Color(0xFF8D6E63);
  static const Color cream = Color(0xFFFFF8F0);
  static const Color charcoal = Color(0xFF3E2723);
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Filter products based on search query
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterProducts(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    if (_searchQuery.isEmpty) return docs;

    final query = _searchQuery.toLowerCase();
    return docs.where((doc) {
      final data = doc.data();
      final name = (data['name'] as String? ?? '').toLowerCase();
      final category = (data['category'] as String? ?? '').toLowerCase();
      return name.contains(query) || category.contains(query);
    }).toList();
  }

  /// Open create product dialog
  void _openCreateDialog() {
    showDialog(
      context: context,
      builder: (context) => ProductFormDialog(
        onSaved: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Product created successfully!'),
              backgroundColor: _CoffeePalette.darkBrown,
            ),
          );
        },
      ),
    );
  }

  /// Open edit product dialog
  void _openEditDialog(String docId, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => ProductFormDialog(
        docId: docId,
        initialData: data,
        onSaved: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Product updated successfully!'),
              backgroundColor: _CoffeePalette.darkBrown,
            ),
          );
        },
      ),
    );
  }

  /// Confirm and delete product
  Future<void> _confirmDelete(String docId, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Product?'),
        content: Text(
          'Are you sure you want to delete "$name"?\n\n'
          'This may affect customers currently using the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _CoffeePalette.charcoal,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance.collection('coffees').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Product deleted'),
          backgroundColor: _CoffeePalette.darkBrown,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete: $e'),
          backgroundColor: _CoffeePalette.charcoal,
        ),
      );
    }
  }

  /// Toggle product availability
  Future<void> _toggleAvailability(String docId, bool currentValue) async {
    try {
      await FirebaseFirestore.instance.collection('coffees').doc(docId).update({
        'isAvailable': !currentValue,
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update: $e'),
          backgroundColor: _CoffeePalette.charcoal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          _buildHeader(),
          const SizedBox(height: 24),

          // Products list
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('coffees')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _CoffeePalette.lightAmber,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, size: 64, color: _CoffeePalette.darkBrown),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load products',
                            style: TextStyle(color: _CoffeePalette.darkBrown),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                final filtered = _filterProducts(docs);

                if (docs.isEmpty) {
                  return _buildEmptyState();
                }

                if (filtered.isEmpty) {
                  return _buildNoResultsState();
                }

                return _buildProductsTable(filtered);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Title
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Products',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.brown.shade900,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage your coffee menu',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.brown.shade500,
                  ),
            ),
          ],
        ),

        // Search and Add button
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Search field
            SizedBox(
              width: 250,
              child: CoffeeHoverSearchBar(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value.trim());
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Add button
            ElevatedButton.icon(
              onPressed: _openCreateDialog,
              icon: const Icon(Icons.add),
              label: const Text('New Product'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.brown.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.coffee_outlined, size: 80, color: Colors.brown.shade300),
          const SizedBox(height: 24),
          Text(
            'No products yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.brown.shade900,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first coffee product to get started.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.brown.shade500,
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _openCreateDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Product'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.brown.shade300),
          const SizedBox(height: 16),
          Text(
            'No products match "$_searchQuery"',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.brown.shade700,
                ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
            child: const Text('Clear search'),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsTable(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: _CoffeePalette.cream,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.brown.shade50),
          dataRowMaxHeight: 72,
          columnSpacing: 24,
          horizontalMargin: 24,
          columns: const [
            DataColumn(label: Text('Image')),
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Category')),
            DataColumn(label: Text('Price')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: docs.map((doc) {
            final data = doc.data();
            final docId = doc.id;
            final name = data['name'] as String? ?? 'Unnamed';
            final category = data['category'] as String? ?? '-';
            final price = (data['price'] as num?)?.toDouble() ?? 0.0;
            final imageUrl = data['imageUrl'] as String? ?? '';
            final isAvailable = data['isAvailable'] as bool? ?? true;

            return DataRow(
              color: WidgetStateProperty.resolveWith<Color?>((states) {
                if (states.contains(WidgetState.hovered)) {
                  return _CoffeePalette.lightAmber.withOpacity(0.5);
                }
                return null;
              }),
              cells: [
                // Image
                DataCell(
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholderImage(),
                          )
                        : _placeholderImage(),
                  ),
                ),

                // Name
                DataCell(
                  Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isAvailable ? _CoffeePalette.darkBrown : Colors.grey,
                      decoration: isAvailable ? null : TextDecoration.lineThrough,
                    ),
                  ),
                ),

                // Category
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.brown.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        fontSize: 12,
                        color: _CoffeePalette.midBrown,
                      ),
                    ),
                  ),
                ),

                // Price
                DataCell(
                  Text(
                    '\$${price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _CoffeePalette.darkBrown,
                    ),
                  ),
                ),

                // Status toggle
                DataCell(
                  Switch(
                    value: isAvailable,
                    onChanged: (_) => _toggleAvailability(docId, isAvailable),
                    activeColor: _CoffeePalette.amber,
                    activeTrackColor: _CoffeePalette.lightAmber,
                    inactiveThumbColor: _CoffeePalette.lightBrown,
                    inactiveTrackColor: Colors.brown.shade200,
                  ),
                ),

                // Actions
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        color: _CoffeePalette.midBrown,
                        tooltip: 'Edit',
                        onPressed: () => _openEditDialog(docId, data),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: _CoffeePalette.charcoal,
                        tooltip: 'Delete',
                        onPressed: () => _confirmDelete(docId, name),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _placeholderImage() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.brown.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(Icons.coffee, color: Colors.brown.shade400),
    );
  }
}
