import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/skeleton_loaders.dart';

class AdminProductsPage extends StatefulWidget {
  const AdminProductsPage({super.key});

  @override
  State<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends State<AdminProductsPage> {
  final _picker = ImagePicker();

  /// Extract the relative storage path from a Supabase public URL.
  /// Returns null if the URL doesn't match the expected pattern.
  String? _extractSupabasePath(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return null;
    const marker = 'product-images/';
    final idx = imageUrl.indexOf(marker);
    if (idx == -1) return null;
    return imageUrl.substring(idx + marker.length);
  }

  /// Show a confirmation dialog and delete the product if confirmed.
  Future<void> _confirmDeleteProduct({
    required String docId,
    required String name,
    required String? imageUrl,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          'Are you sure you want to delete "$name"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Delete from Firestore first.
    try {
      await FirebaseFirestore.instance.collection('coffees').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product deleted.')),
      );
    } catch (e) {
      debugPrint('Firestore delete error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete product. Please try again.'),
        ),
      );
      return; // Don't attempt Supabase cleanup if Firestore failed.
    }

    // Best-effort cleanup of Supabase image.
    final relativePath = _extractSupabasePath(imageUrl);
    if (relativePath != null) {
      try {
        final supabase = Supabase.instance.client;
        await supabase.storage.from('product-images').remove([relativePath]);
      } catch (e) {
        debugPrint('Supabase image cleanup failed (non-blocking): $e');
      }
    }
  }

  Uint8List _processProductImage(Uint8List originalBytes) {
    try {
      final decoded = img.decodeImage(originalBytes);
      if (decoded == null) return originalBytes;

      img.Image processed = decoded;

      // Trim fully transparent borders if present.
      processed = img.trim(processed, mode: img.TrimMode.transparent);

      // Square center crop.
      final size = math.min(processed.width, processed.height);
      final offsetX = (processed.width - size) ~/ 2;
      final offsetY = (processed.height - size) ~/ 2;
      processed = img.copyCrop(
        processed,
        offsetX,
        offsetY,
        size,
        size,
      );

      // Resize down if very large (keep things reasonable).
      const targetSize = 600;
      if (processed.width > targetSize || processed.height > targetSize) {
        processed = img.copyResize(
          processed,
          width: targetSize,
          height: targetSize,
        );
      }

      // Composite onto a coffee-themed background (no transparency).
      final bg = img.Image(
        processed.width,
        processed.height,
      );
      img.fill(bg, img.getColor(0xFF, 0xF8, 0xF0));
      img.drawImage(bg, processed);

      final jpgBytes = img.encodeJpg(bg, quality: 85);
      return Uint8List.fromList(jpgBytes);
    } catch (_) {
      // On any error, fall back to original bytes so the upload still works.
      return originalBytes;
    }
  }

  Future<void> _openAddProductDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final priceController = TextEditingController();
    final categoryController = TextEditingController();
    Uint8List? imageBytes;
    String? imageName;

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Add Product'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          prefixIcon: Icon(Icons.coffee),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter a product name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          prefixIcon: Icon(Icons.description),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Price',
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter a price';
                          }
                          final parsed = double.tryParse(value);
                          if (parsed == null || parsed <= 0) {
                            return 'Enter a valid positive number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: categoryController,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter a category';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () async {
                              final picked = await _picker.pickImage(
                                source: ImageSource.gallery,
                                maxWidth: 800,
                                imageQuality: 85,
                              );
                              if (picked == null) return;
                              final bytes = await picked.readAsBytes();
                              setStateDialog(() {
                                imageBytes = bytes;
                                imageName = picked.name;
                              });
                            },
                            icon: const Icon(Icons.image),
                            label: const Text('Pick Image'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              imageName ?? 'No image selected',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown[400],
                  ),
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    if (imageBytes == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please pick an image'),
                        ),
                      );
                      return;
                    }

                    // Pre-process image to trim transparency, square it, and
                    // composite onto a coffee-colored background.
                    final processedBytes = _processProductImage(imageBytes!);

                    String? publicUrl;
                    try {
                      final supabase = Supabase.instance.client;
                      final timestamp = DateTime.now().millisecondsSinceEpoch;
                      final path = 'products/$timestamp.jpg';

                      await supabase.storage
                          .from('product-images')
                          .uploadBinary(
                            path,
                            processedBytes,
                            fileOptions: const FileOptions(
                              contentType: 'image/jpeg',
                            ),
                          );

                      publicUrl = supabase.storage
                          .from('product-images')
                          .getPublicUrl(path);
                    } catch (e) {
                      debugPrint('Supabase upload error: $e');
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Image upload failed: $e'),
                        ),
                      );
                      return;
                    }

                    try {
                      final price = double.parse(priceController.text.trim());

                      await FirebaseFirestore.instance
                          .collection('coffees')
                          .add({
                        'name': nameController.text.trim(),
                        'description': descriptionController.text.trim(),
                        'price': price,
                        'category': categoryController.text.trim(),
                        'imageUrl': publicUrl,
                        'createdAt': FieldValue.serverTimestamp(),
                      });

                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Product added')),
                      );
                    } catch (e) {
                      debugPrint('Firestore write error: $e');
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Saving product failed: $e'),
                        ),
                      );
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(int productCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.coffee, color: Colors.brown[700], size: 28),
              const SizedBox(width: 12),
              const Text(
                'Products',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Manage the coffee menu shown in the customer app.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.brown.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Total products: $productCount',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.brown[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.coffee_outlined,
              size: 80,
              color: Colors.brown[300],
            ),
            const SizedBox(height: 16),
            const Text(
              'No products yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Your coffee menu is empty.",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              "Tap the 'Add Product' button below to create your first coffee.",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _openAddProductDialog,
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.brown[400],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.brown.shade50,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddProductDialog,
        backgroundColor: Colors.brown[400],
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('coffees')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SkeletonLoaders.card(height: 100),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SkeletonLoaders.listItem(),
                      ),
                      childCount: 5,
                    ),
                  ),
                ),
              ],
            );
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Failed to load products'));
          }

          final docs = snapshot.data?.docs ?? [];

          return CustomScrollView(
            slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildHeader(docs.length),
                ),
              ),

              // Empty state or product list
              if (docs.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final doc = docs[index];
                        final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
                        final docId = doc.id;
                        final name = data['name'] as String? ?? 'Unnamed';
                        final price =
                            (data['price'] as num?)?.toDouble() ?? 0.0;
                        final category =
                            data['category'] as String? ?? 'Unknown';
                        final imageUrl = data['imageUrl'] as String?;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: imageUrl != null && imageUrl.isNotEmpty
                                    ? Image.network(
                                        imageUrl,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        width: 56,
                                        height: 56,
                                        color: Colors.brown.shade100,
                                        child: Icon(
                                          Icons.coffee,
                                          color: Colors.brown.shade700,
                                        ),
                                      ),
                              ),
                              title: Text(name),
                              subtitle: Text(
                                '$category • \$${price.toStringAsFixed(2)}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                color: Colors.red[400],
                                tooltip: 'Delete product',
                                onPressed: () => _confirmDeleteProduct(
                                  docId: docId,
                                  name: name,
                                  imageUrl: imageUrl,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: docs.length,
                    ),
                  ),
                ),

              // Bottom padding for FAB
              const SliverToBoxAdapter(
                child: SizedBox(height: 80),
              ),
            ],
          );
        },
      ),
    );
  }
}
