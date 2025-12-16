import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../widgets/app_snackbars.dart';
import 'order_details_page.dart';
import 'login_screen.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  bool _hasShownError = false;

  String _formatDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final date = '${local.year}-${twoDigits(local.month)}-${twoDigits(local.day)}';
    final time = '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
    return '$date $time';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Order History'),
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Login to view your orders',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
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
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final stream = FirebaseFirestore.instance
        .collection('orders')
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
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
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              if (!_hasShownError && mounted) {
                _hasShownError = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    AppSnackBars.error('Failed to load orders. Please try again.'),
                  );
                });
              }
              return const Center(
                child: Text('Unable to load orders.'),
              );
            }

            final docs = snapshot.data?.docs.toList() ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text(
                  'You have no orders yet.',
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
              );
            }

            // Sort by timestamp descending in Dart to avoid index issues.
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

            return ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
                final timestamp = data['timestamp'];
                final dateTime =
                    timestamp is Timestamp ? timestamp.toDate() : DateTime.now();
                final formattedDate = _formatDate(dateTime);

                final totalPrice =
                    (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
                final items = (data['items'] as List<dynamic>? ?? []);
                final status = (data['status'] as String?) ?? 'pending';
                final paymentMethod = (data['paymentMethod'] as String?) ?? 'cash';

                final statusLabel = status[0].toUpperCase() + status.substring(1);
                final paymentLabel = paymentMethod == 'gcash' ? 'GCash' : 'Cash';

                return GestureDetector(
                  onTap: () {
                    debugPrint('✅ Order card tapped: ${doc.id}');
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => OrderDetailsPage(
                          orderId: doc.id,
                        ),
                      ),
                    );
                  },
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                    color: const Color(0xFFFFF8F0),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Order',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: status == 'completed'
                                      ? Colors.brown.shade100
                                      : status == 'cancelled'
                                          ? Colors.grey.shade200
                                          : Colors.amber.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      status == 'completed'
                                          ? Icons.check_circle
                                          : status == 'cancelled'
                                              ? Icons.cancel
                                              : Icons.schedule,
                                      size: 12,
                                      color: status == 'completed'
                                          ? Colors.brown.shade700
                                          : status == 'cancelled'
                                              ? Colors.grey.shade700
                                              : Colors.amber.shade900,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      statusLabel,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: status == 'completed'
                                            ? Colors.brown.shade700
                                            : status == 'cancelled'
                                                ? Colors.grey.shade700
                                                : Colors.amber.shade900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Payment: $paymentLabel',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Divider(),
                          const SizedBox(height: 8),
                          ...items.map((item) {
                            if (item is! Map<String, dynamic>) {
                              return const SizedBox();
                            }
                            final name = item['name'] as String? ?? '';
                            final quantity = item['quantity'] as int? ?? 0;
                            final price =
                                (item['price'] as num?)?.toDouble() ?? 0.0;
                            final lineTotal = price * quantity;

                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 6.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$name x$quantity',
                                      style:
                                          const TextStyle(fontSize: 14),
                                    ),
                                  ),
                                  Text(
                                    '\$${lineTotal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          const SizedBox(height: 8),
                          const Divider(),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '\$${totalPrice.toStringAsFixed(2)}',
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
                  ),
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
