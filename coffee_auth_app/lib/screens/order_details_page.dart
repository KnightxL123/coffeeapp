import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrderDetailsPage extends StatelessWidget {
  final String orderId;

  const OrderDetailsPage({
    super.key,
    required this.orderId,
  });

  String _formatDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final date = '${local.year}-${twoDigits(local.month)}-${twoDigits(local.day)}';
    final time = '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
    return '$date $time';
  }

  Future<void> _cancelOrder(BuildContext context, String paymentMethod) async {
    final isGcash = paymentMethod == 'gcash';

    try {
      final updates = <String, dynamic>{
        'status': 'cancelled',
        'cancelledBy': 'customer',
        'cancelledAt': FieldValue.serverTimestamp(),
      };

      if (isGcash) {
        updates['refundStatus'] = 'refunded';
        updates['refundMethod'] = 'gcash';
        updates['refundAt'] = FieldValue.serverTimestamp();
      }

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update(updates);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isGcash
                ? 'Order cancelled and refund recorded.'
                : 'Order cancelled.',
          ),
          backgroundColor: Colors.brown.shade400,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to cancel order. Please try again.'),
          backgroundColor: Colors.brown.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .doc(orderId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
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
              child: const Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return Container(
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
              child: const Center(child: Text('Order not found.')),
            );
          }

          final orderData = (snapshot.data!.data() as Map<String, dynamic>?) ??
              <String, dynamic>{};
          final timestamp = orderData['timestamp'];
          final dateTime =
              timestamp is Timestamp ? timestamp.toDate() : DateTime.now();

          final formattedDate = _formatDate(dateTime);
          final totalPrice = (orderData['totalPrice'] as num?)?.toDouble() ?? 0.0;
          final items = (orderData['items'] as List<dynamic>?) ?? [];
          final userName = orderData['userName'] as String? ?? '';
          final userEmail = orderData['userEmail'] as String? ?? '';
          final status = (orderData['status'] as String?) ?? 'pending';
          final paymentMethod = (orderData['paymentMethod'] as String?) ?? 'cash';

          final paymentLabel = paymentMethod == 'gcash' ? 'GCash / e-wallet' : 'Cash at counter';
          final statusLabel = status[0].toUpperCase() + status.substring(1);

          return _buildOrderContent(
            context,
            formattedDate: formattedDate,
            totalPrice: totalPrice,
            items: items,
            userName: userName,
            userEmail: userEmail,
            status: status,
            statusLabel: statusLabel,
            paymentMethod: paymentMethod,
            paymentLabel: paymentLabel,
          );
        },
      ),
    );
  }

  Widget _buildOrderContent(
    BuildContext context, {
    required String formattedDate,
    required double totalPrice,
    required List<dynamic> items,
    required String userName,
    required String userEmail,
    required String status,
    required String statusLabel,
    required String paymentMethod,
    required String paymentLabel,
  }) {
    return Container(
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
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Order ID: $orderId',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formattedDate,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              _buildStatusBadge(status, statusLabel, paymentLabel),
              const SizedBox(height: 12),
              if (userName.isNotEmpty || userEmail.isNotEmpty)
                _buildCustomerInfo(userName, userEmail),
              const Text(
                'Items',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    if (item is! Map<String, dynamic>) {
                      return const SizedBox();
                    }
                    return _buildItemCard(item);
                  },
                ),
              ),
              const SizedBox(height: 12),
              _buildTotalRow(totalPrice),
              const SizedBox(height: 16),
              if (status == 'pending')
                _buildCancelButton(context, paymentMethod),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, String statusLabel, String paymentLabel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: status == 'completed'
            ? Colors.brown.shade100
            : status == 'cancelled'
                ? Colors.grey.shade200
                : status == 'preparing'
                    ? Colors.orange.shade100
                    : Colors.amber.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status == 'completed'
                ? Icons.check_circle
                : status == 'cancelled'
                    ? Icons.cancel
                    : status == 'preparing'
                        ? Icons.coffee_maker
                        : Icons.schedule,
            size: 16,
            color: status == 'completed'
                ? Colors.brown.shade700
                : status == 'cancelled'
                    ? Colors.grey.shade700
                    : status == 'preparing'
                        ? Colors.orange.shade700
                        : Colors.amber.shade900,
          ),
          const SizedBox(width: 6),
          Text(
            statusLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: status == 'completed'
                  ? Colors.brown.shade700
                  : status == 'cancelled'
                      ? Colors.grey.shade700
                      : status == 'preparing'
                          ? Colors.orange.shade700
                          : Colors.amber.shade900,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 1,
            height: 16,
            color: Colors.black12,
          ),
          const SizedBox(width: 12),
          Text(
            paymentLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerInfo(String userName, String userEmail) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Customer',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        if (userName.isNotEmpty)
          Text(
            userName,
            style: const TextStyle(fontSize: 14),
          ),
        if (userEmail.isNotEmpty)
          Text(
            userEmail,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildItemCard(Map<String, dynamic> item) {
    final name = item['name'] as String? ?? '';
    final quantity = item['quantity'] as int? ?? 0;
    final price = (item['price'] as num?)?.toDouble() ?? 0.0;
    final lineTotal = price * quantity;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 1,
      color: const Color(0xFFFFF8F0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'x $quantity',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${price.toStringAsFixed(2)} each',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${lineTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalRow(double totalPrice) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Total',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '\$${totalPrice.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.brown,
          ),
        ),
      ],
    );
  }

  Widget _buildCancelButton(BuildContext context, String paymentMethod) {
    return OutlinedButton.icon(
      onPressed: () => _cancelOrder(context, paymentMethod),
      icon: const Icon(Icons.cancel_outlined, size: 18),
      label: Text(
        paymentMethod == 'gcash' ? 'Cancel order & refund' : 'Cancel order',
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.brown.shade700,
        side: BorderSide(color: Colors.brown.shade300),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
