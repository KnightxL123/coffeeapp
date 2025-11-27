import 'dart:typed_data';
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductFormDialog extends StatefulWidget {
  /// If provided, the dialog is in edit mode
  final String? docId;
  final Map<String, dynamic>? initialData;
  final VoidCallback? onSaved;

  const ProductFormDialog({
    super.key,
    this.docId,
    this.initialData,
    this.onSaved,
  });

  bool get isEditMode => docId != null;

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _categoryController;
  late final TextEditingController _imageUrlController;
  late bool _isAvailable;

  bool _isLoading = false;
  String? _errorMessage;

  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _isUploadingImage = false;

  // Common categories for dropdown suggestions
  static const _categories = ['Coffee', 'Tea', 'Pastry', 'Combos', 'Other'];

  @override
  void initState() {
    super.initState();
    final data = widget.initialData ?? {};

    _nameController = TextEditingController(text: data['name'] as String? ?? '');
    _descriptionController = TextEditingController(text: data['description'] as String? ?? '');
    _priceController = TextEditingController(
      text: data['price'] != null ? (data['price'] as num).toString() : '',
    );
    _categoryController = TextEditingController(text: data['category'] as String? ?? '');
    _imageUrlController = TextEditingController(text: data['imageUrl'] as String? ?? '');
    _isAvailable = data['isAvailable'] as bool? ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _categoryController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    // Native web file picker using dart:html
    final input = html.FileUploadInputElement()..accept = 'image/*';
    input.click();

    input.onChange.first.then((_) async {
      final file = input.files?.first;
      if (file == null) return;

      final reader = html.FileReader();
      reader.readAsArrayBuffer(file);
      await reader.onLoad.first;

      final result = reader.result;
      late Uint8List bytes;
      if (result is ByteBuffer) {
        bytes = Uint8List.view(result);
      } else if (result is Uint8List) {
        bytes = result;
      } else {
        setState(() {
          _errorMessage = 'Could not read selected file.';
        });
        return;
      }

      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName = file.name;
        _isUploadingImage = true;
        _errorMessage = null;
      });

      try {
        final supabase = Supabase.instance.client;
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final path = 'products/$timestamp-${file.name}';

        await supabase.storage.from('product-images').uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(
                contentType: file.type.isNotEmpty ? file.type : 'image/jpeg',
              ),
            );

        final publicUrl =
            supabase.storage.from('product-images').getPublicUrl(path);

        setState(() {
          _imageUrlController.text = publicUrl;
          _isUploadingImage = false;
        });
      } catch (e) {
        setState(() {
          _errorMessage = 'Image upload failed: $e';
          _isUploadingImage = false;
        });
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;

    final productData = {
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'price': price,
      'category': _categoryController.text.trim(),
      'imageUrl': _imageUrlController.text.trim(),
      'isAvailable': _isAvailable,
    };

    try {
      if (widget.isEditMode) {
        // Update existing product
        await FirebaseFirestore.instance
            .collection('coffees')
            .doc(widget.docId)
            .update(productData);
      } else {
        // Create new product with timestamp
        await FirebaseFirestore.instance.collection('coffees').add({
          ...productData,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved?.call();
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to save: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Icon(
                        widget.isEditMode ? Icons.edit : Icons.add_circle,
                        color: Colors.brown.shade600,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        widget.isEditMode ? 'Edit Product' : 'New Product',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.brown.shade900,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Error message
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Name field
                  TextFormField(
                    controller: _nameController,
                    decoration: _inputDecoration('Product Name', Icons.coffee),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a product name';
                      }
                      return null;
                    },
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  // Description field
                  TextFormField(
                    controller: _descriptionController,
                    decoration: _inputDecoration('Description', Icons.description),
                    maxLines: 3,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  // Price field
                  TextFormField(
                    controller: _priceController,
                    decoration: _inputDecoration('Price', Icons.attach_money),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a price';
                      }
                      final parsed = double.tryParse(value.trim());
                      if (parsed == null || parsed < 0) {
                        return 'Enter a valid price (≥ 0)';
                      }
                      return null;
                    },
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  // Category field with dropdown suggestions
                  Autocomplete<String>(
                    initialValue: TextEditingValue(text: _categoryController.text),
                    optionsBuilder: (textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return _categories;
                      }
                      return _categories.where((category) =>
                          category.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (selection) {
                      _categoryController.text = selection;
                    },
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      // Sync with our controller
                      controller.text = _categoryController.text;
                      controller.addListener(() {
                        _categoryController.text = controller.text;
                      });

                      return TextFormField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: _inputDecoration('Category', Icons.category),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a category';
                          }
                          final normalized = value.trim().toLowerCase();
                          final isValid = _categories.any(
                            (c) => c.toLowerCase() == normalized,
                          );
                          if (!isValid) {
                            return 'Use one of: Coffee, Tea, Pastry, Combos, Other';
                          }
                          return null;
                        },
                        textInputAction: TextInputAction.next,
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _isUploadingImage ? null : _pickAndUploadImage,
                        icon: const Icon(Icons.image),
                        label: Text(
                          _isUploadingImage ? 'Uploading...' : 'Upload Image',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _pickedImageName ?? 'No file selected',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _imageUrlController,
                    decoration: _inputDecoration('Image URL', Icons.link),
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 8),

                  if (_imageUrlController.text.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _imageUrlController.text,
                        height: 120,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('Invalid image URL'),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Availability toggle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.brown.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _isAvailable ? Icons.visibility : Icons.visibility_off,
                              color: _isAvailable ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _isAvailable ? 'Available' : 'Hidden',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Colors.brown.shade800,
                              ),
                            ),
                          ],
                        ),
                        Switch(
                          value: _isAvailable,
                          onChanged: (value) => setState(() => _isAvailable = value),
                          activeColor: Colors.green,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Action buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed:
                            _isLoading || _isUploadingImage ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.brown.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(widget.isEditMode ? 'Update' : 'Create'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.brown.shade400),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.brown.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.brown.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.brown.shade500, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }
}
