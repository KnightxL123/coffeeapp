import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/cart_item.dart';
import '../widgets/app_snackbars.dart';
import 'order_history_page.dart';

class CheckoutPage extends StatefulWidget {
  final List<CartItem> cartItems;
  final VoidCallback onCartCleared;

  const CheckoutPage({
    super.key,
    required this.cartItems,
    required this.onCartCleared,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  String _selectedPaymentMethod = 'cash'; // 'cash' or 'gcash'

  double get _totalPrice {
    double total = 0;
    for (final item in widget.cartItems) {
      total += item.totalPrice;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Summary'),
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
          child: widget.cartItems.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: widget.cartItems.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = widget.cartItems[index];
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
                            child: _buildSummaryItem(item),
                          );
                        },
                      ),
                    ),
                    _buildTotalSection(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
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
          children: const [
            Icon(
              Icons.local_cafe_outlined,
              size: 72,
              color: Colors.brown,
            ),
            SizedBox(height: 16),
            Text(
              'Your cart is empty',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Add some delicious coffee from the menu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(CartItem item) {
    return Container(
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
                child: item.coffee.imageUrl.isNotEmpty
                    ? Image.network(
                        item.coffee.imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => _buildProductPlaceholder(),
                      )
                    : _buildProductPlaceholder(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.coffee.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.brown.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.size,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '₱${item.price.toStringAsFixed(0)} each',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'x ${item.quantity}',
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  '₱${item.totalPrice.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.brown,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductPlaceholder() {
    return Center(
      child: Icon(
        Icons.local_cafe,
        color: Colors.brown.shade300,
        size: 28,
      ),
    );
  }

  Widget _buildTotalSection() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.brown.shade50,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '₱${_totalPrice.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.brown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Payment method',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          RadioListTile<String>(
            value: 'cash',
            groupValue: _selectedPaymentMethod,
            onChanged: (value) {
              if (value == null) return;
              setState(() => _selectedPaymentMethod = value);
            },
            title: const Text('Pay at counter (cash)'),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          RadioListTile<String>(
            value: 'gcash',
            groupValue: _selectedPaymentMethod,
            onChanged: (value) {
              if (value == null) return;
              setState(() => _selectedPaymentMethod = value);
            },
            title: const Text('GCash / e-wallet'),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: widget.cartItems.isEmpty
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);

                      try {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null) {
                          throw Exception('User not logged in');
                        }

                        // Check if user is disabled
                        final userDoc = await FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.uid)
                            .get();
                        final userData = userDoc.data();
                        final isDisabled = userData?['isDisabled'] as bool? ?? false;

                        if (isDisabled) {
                          messenger.showSnackBar(
                            AppSnackBars.error('Your account is disabled. You cannot place orders.'),
                          );
                          return;
                        }

                        final functionItems = widget.cartItems
                            .map((item) => {
                                  'coffeeId': item.coffee.id,
                                  'quantity': item.quantity,
                                  'size': item.size,
                                  'price': item.price,
                                })
                            .toList();

                        final callable =
                            FirebaseFunctions.instance.httpsCallable('placeOrder');
                        final result = await callable.call({
                          'paymentMethod': _selectedPaymentMethod,
                          'items': functionItems,
                        });

                        final resultData = result.data;
                        final data = resultData is Map
                            ? Map<String, dynamic>.from(resultData as Map)
                            : <String, dynamic>{};

                        final orderId = data['orderId'] as String?;
                        final returnedItemsRaw = data['items'] as List?;
                        final returnedItems = (returnedItemsRaw ?? [])
                            .whereType<Map>()
                            .map((e) => Map<String, dynamic>.from(e))
                            .toList();
                        final totalPrice =
                            (data['totalPrice'] as num?)?.toDouble() ?? _totalPrice;
                        final orderTimestamp = DateTime.now();

                        if (orderId == null || orderId.isEmpty) {
                          throw Exception('Invalid orderId returned from server');
                        }

                        if (!mounted) return;

                        setState(() {
                          widget.cartItems.clear();
                        });
                        widget.cartItems.clear();
                        widget.onCartCleared();
                        messenger.showSnackBar(
                          AppSnackBars.success('Order placed successfully!'),
                        );

                        await _showOrderReceipt(
                          orderId: orderId,
                          timestamp: orderTimestamp,
                          items: returnedItems,
                          totalPrice: totalPrice,
                          paymentMethod: _selectedPaymentMethod,
                        );
                      } on FirebaseFunctionsException catch (e) {
                        messenger.showSnackBar(
                          AppSnackBars.error(
                            e.message ?? 'Failed to place order. Please try again.',
                          ),
                        );
                      } catch (e) {
                        messenger.showSnackBar(
                          AppSnackBars.error('Failed to place order. Please try again.'),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.brown[400],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text(
                'Confirm Order',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrderReceipt({
    required String orderId,
    required DateTime timestamp,
    required List<Map<String, dynamic>> items,
    required double totalPrice,
    required String paymentMethod,
  }) async {
    if (!mounted) return;

    final totalItems = items.fold<int>(
      0,
      (sum, item) => sum + ((item['quantity'] as int?) ?? 0),
    );

    final itemNames = items
        .map((item) => item['name'] as String? ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    final previewNames = itemNames.take(3).toList();
    final extraCount = itemNames.length - previewNames.length;

    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final local = timestamp.toLocal();
    final formattedDate =
        '${local.year}-${twoDigits(local.month)}-${twoDigits(local.day)} ${twoDigits(local.hour)}:${twoDigits(local.minute)}';

    final paymentLabel = () {
      switch (paymentMethod) {
        case 'gcash':
          return 'GCash / e-wallet';
        case 'cash':
        default:
          return 'Pay at counter (cash)';
      }
    }();

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final textTheme = theme.textTheme;

        return Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.95, end: 1.0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Opacity(
                  opacity: value.clamp(0.0, 1.0),
                  child: child,
                ),
              );
            },
            child: Material(
              color: Colors.transparent,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(20),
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
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 40,
                          color: Colors.brown[400],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Order confirmed',
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.brown.shade900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your coffee is being prepared.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.brown.shade400,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(
                        color: Colors.brown.shade100,
                        height: 1,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Order ID',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.brown.shade400,
                        ),
                      ),
                      Text(
                        orderId,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: Colors.brown.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Placed on',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.brown.shade400,
                        ),
                      ),
                      Text(
                        formattedDate,
                        style: textTheme.bodyMedium?.copyWith(
                          color: Colors.brown.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Payment',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.brown.shade400,
                        ),
                      ),
                      Text(
                        paymentLabel,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: Colors.brown.shade800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8F0),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order summary',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Colors.brown.shade900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$totalItems item${totalItems == 1 ? '' : 's'}',
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.brown.shade700,
                              ),
                            ),
                            if (previewNames.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                [
                                  ...previewNames,
                                  if (extraCount > 0) '…+$extraCount more',
                                ].join(', '),
                                style: textTheme.bodySmall?.copyWith(
                                  color: Colors.brown.shade500,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.brown.shade900,
                                  ),
                                ),
                                Text(
                                  '\$${totalPrice.toStringAsFixed(2)}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.brown,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            Navigator.of(dialogContext).push(
                              MaterialPageRoute(
                                builder: (context) => const OrderHistoryPage(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.brown[400],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text('View my orders'),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          Navigator.popUntil(
                            dialogContext,
                            (route) => route.isFirst,
                          );
                        },
                        child: Text(
                          'Back to home',
                          style: TextStyle(
                            color: Colors.brown.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
