import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/coffee_hover_card.dart';

/// Neutral coffee palette constants (no red/green)
class _CoffeePalette {
  static const Color amber = Color(0xFFD7B68A);
  static const Color lightAmber = Color(0xFFF5E6D3);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color midBrown = Color(0xFF6D4C41);
  static const Color lightBrown = Color(0xFF8D6E63);
  static const Color greyBrown = Color(0xFF795548);
  static const Color cream = Color(0xFFFFF8F0);
  static const Color charcoal = Color(0xFF3E2723);
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  String? _selectedStatus; // null = All
  String _dateFilter = 'all'; // all, today, week, month
  String _searchQuery = '';
  String? _selectedOrderId;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Apply filters to orders list
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _applyFilters(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
  ) {
    var filtered = orders;

    // Status filter
    if (_selectedStatus != null) {
      filtered = filtered.where((doc) {
        final data = doc.data();
        final status = data['status'] as String? ?? 'pending';
        return status == _selectedStatus;
      }).toList();
    }

    // Date filter
    if (_dateFilter != 'all') {
      final now = DateTime.now();
      DateTime cutoff;

      switch (_dateFilter) {
        case 'today':
          cutoff = DateTime(now.year, now.month, now.day);
          break;
        case 'week':
          cutoff = now.subtract(const Duration(days: 7));
          break;
        case 'month':
          cutoff = now.subtract(const Duration(days: 30));
          break;
        default:
          cutoff = DateTime(2000);
      }

      filtered = filtered.where((doc) {
        final data = doc.data();
        final timestamp = data['timestamp'];
        if (timestamp == null) return false;
        final date = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();
        return date.isAfter(cutoff);
      }).toList();
    }

    // Text search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((doc) {
        final data = doc.data();
        final userName = (data['userName'] as String? ?? '').toLowerCase();
        final userEmail = (data['userEmail'] as String? ?? '').toLowerCase();
        final orderId = doc.id.toLowerCase();
        return userName.contains(query) ||
            userEmail.contains(query) ||
            orderId.contains(query);
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final isWideScreen = MediaQuery.of(context).size.width >= 900;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(),
          const SizedBox(height: 16),

          // Filters
          _buildFilters(),
          const SizedBox(height: 24),

          // Main content
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _buildErrorState();
                }

                final allOrders = snapshot.data?.docs ?? [];
                final filteredOrders = _applyFilters(allOrders);

                if (allOrders.isEmpty) {
                  return _buildEmptyState(hasAnyOrders: false);
                }

                if (filteredOrders.isEmpty) {
                  return _buildEmptyState(hasAnyOrders: true);
                }

                if (isWideScreen) {
                  return _buildWideLayout(filteredOrders);
                } else {
                  return _buildNarrowLayout(filteredOrders);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Orders',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.brown.shade900,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Manage customer orders and update their status',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.brown.shade500,
              ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFFFFF8F0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search field
            CoffeeHoverSearchBar(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by name, email, or order ID...',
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
            const SizedBox(height: 16),

            // Status filter
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Status:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.brown.shade700,
                  ),
                ),
                _buildStatusChip('All', null),
                _buildStatusChip('Pending', 'pending'),
                _buildStatusChip('Preparing', 'preparing'),
                _buildStatusChip('Completed', 'completed'),
                _buildStatusChip('Cancelled', 'cancelled'),
              ],
            ),
            const SizedBox(height: 12),

            // Date filter
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Date:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.brown.shade700,
                  ),
                ),
                _buildDateChip('All', 'all'),
                _buildDateChip('Today', 'today'),
                _buildDateChip('Last 7 days', 'week'),
                _buildDateChip('Last 30 days', 'month'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, String? value) {
    final isSelected = _selectedStatus == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedStatus = selected ? value : null);
      },
      selectedColor: Colors.brown.shade400,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.brown.shade700,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildDateChip(String label, String value) {
    final isSelected = _dateFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _dateFilter = value);
      },
      selectedColor: Colors.brown.shade400,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.brown.shade700,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildWideLayout(List<QueryDocumentSnapshot<Map<String, dynamic>>> orders) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left: Orders list
        Expanded(
          flex: 3,
          child: _buildOrdersList(orders),
        ),
        const SizedBox(width: 24),
        // Right: Order detail
        Expanded(
          flex: 2,
          child: _selectedOrderId != null
              ? _buildOrderDetailPanel(_selectedOrderId!, orders)
              : _buildEmptyDetailPanel(),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout(List<QueryDocumentSnapshot<Map<String, dynamic>>> orders) {
    return _buildOrdersList(orders);
  }

  Widget _buildOrdersList(List<QueryDocumentSnapshot<Map<String, dynamic>>> orders) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFFFFF8F0),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final doc = orders[index];
          final data = doc.data();
          final isSelected = doc.id == _selectedOrderId;
          return _buildOrderCard(doc.id, data, isSelected);
        },
      ),
    );
  }

  Widget _buildOrderCard(String orderId, Map<String, dynamic> data, bool isSelected) {
    final userName = data['userName'] as String? ?? 'Unknown';
    final userEmail = data['userEmail'] as String? ?? '';
    final totalPrice = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
    final items = data['items'] as List? ?? [];
    final timestamp = data['timestamp'];
    final status = data['status'] as String? ?? 'pending';
    final date = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();
    final paymentMethod = data['paymentMethod'] as String? ?? 'cash';
    final refundStatus = data['refundStatus'] as String? ?? '';
    final paymentLabel = paymentMethod == 'gcash' ? 'GCash' : 'Cash';
    final hasRefund = refundStatus == 'refunded';

    return GestureDetector(
      onTap: () {
        setState(() => _selectedOrderId = orderId);

        // On narrow screens, show bottom sheet
        if (MediaQuery.of(context).size.width < 900) {
          _showOrderDetailSheet(orderId, data);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.brown.shade100 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: Colors.brown.shade400, width: 2)
              : Border.all(color: Colors.brown.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: _CoffeePalette.darkBrown,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (userEmail.isNotEmpty)
                          Text(
                            userEmail,
                            style: TextStyle(
                              fontSize: 12,
                              color: _CoffeePalette.lightBrown,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shopping_bag, size: 16, color: _CoffeePalette.lightBrown),
                      const SizedBox(width: 4),
                      Text(
                        '${items.length} items',
                        style: TextStyle(fontSize: 14, color: _CoffeePalette.lightBrown),
                      ),
                    ],
                  ),
                  Text(
                    '\$${totalPrice.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _CoffeePalette.darkBrown,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Payment: $paymentLabel',
                    style: TextStyle(
                      fontSize: 12,
                      color: _CoffeePalette.lightBrown,
                    ),
                  ),
                  if (hasRefund)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _CoffeePalette.amber.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Refunded',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _CoffeePalette.darkBrown,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${orderId.substring(0, 8)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: _CoffeePalette.greyBrown,
                      fontFamily: 'monospace',
                    ),
                  ),
                  Text(
                    _formatDate(date),
                    style: TextStyle(fontSize: 12, color: _CoffeePalette.lightBrown),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    IconData icon;

    switch (status) {
      case 'pending':
        color = _CoffeePalette.amber;
        icon = Icons.schedule;
        break;
      case 'preparing':
        color = _CoffeePalette.midBrown;
        icon = Icons.coffee_maker;
        break;
      case 'completed':
        color = _CoffeePalette.darkBrown;
        icon = Icons.check_circle;
        break;
      case 'cancelled':
        color = _CoffeePalette.greyBrown;
        icon = Icons.cancel;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status[0].toUpperCase() + status.substring(1),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderDetailPanel(
    String orderId,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
  ) {
    final doc = orders.firstWhere(
      (d) => d.id == orderId,
      orElse: () => orders.first,
    );
    final data = doc.data();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFFFFF8F0),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _buildOrderDetailContent(orderId, data),
      ),
    );
  }

  Widget _buildOrderDetailContent(String orderId, Map<String, dynamic> data) {
    final userName = data['userName'] as String? ?? 'Unknown';
    final userEmail = data['userEmail'] as String? ?? '-';
    final userId = data['userId'] as String? ?? '-';
    final totalPrice = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
    final items = data['items'] as List? ?? [];
    final timestamp = data['timestamp'];
    final status = data['status'] as String? ?? 'pending';
    final paymentMethod = data['paymentMethod'] as String? ?? 'cash';
    final paymentStatus = data['paymentStatus'] as String? ?? 'unpaid';
    final refundStatus = data['refundStatus'] as String? ?? '';
    final paymentLabel = paymentMethod == 'gcash' ? 'GCash' : 'Cash at counter';
    final isRefunded = refundStatus == 'refunded';
    final paymentStatusLabel = paymentStatus[0].toUpperCase() + paymentStatus.substring(1);
    final date = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Details',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.brown.shade900,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID: $orderId',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            _buildStatusBadge(status),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _formatDate(date),
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.brown.shade100),
          ),
          child: Row(
            children: [
              Icon(Icons.payments_outlined, size: 18, color: Colors.brown.shade400),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payment: $paymentLabel',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isRefunded ? 'Refunded' : 'Status: $paymentStatusLabel',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.brown.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Customer section
        _buildSectionTitle('Customer'),
        const SizedBox(height: 8),
        _buildInfoRow(Icons.person, userName),
        _buildInfoRow(Icons.email, userEmail),
        _buildInfoRow(Icons.badge, userId, isMono: true),
        const SizedBox(height: 24),

        // Items section
        _buildSectionTitle('Items'),
        const SizedBox(height: 8),
        ...items.map((item) {
          if (item is! Map<String, dynamic>) return const SizedBox();
          final name = item['name'] as String? ?? 'Unknown';
          final quantity = item['quantity'] as int? ?? 0;
          final price = (item['price'] as num?)?.toDouble() ?? 0.0;
          final lineTotal = price * quantity;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '\$${price.toStringAsFixed(2)} × $quantity',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '\$${lineTotal.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),

        // Total
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _CoffeePalette.lightAmber,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total (${items.length} items)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _CoffeePalette.darkBrown,
                ),
              ),
              Text(
                '\$${totalPrice.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _CoffeePalette.darkBrown,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Status controls
        _buildSectionTitle('Update Status'),
        const SizedBox(height: 12),
        _buildStatusControls(orderId, status),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.brown.shade700,
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String value, {bool isMono = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.brown.shade400),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: isMono ? 'monospace' : null,
                fontSize: isMono ? 11 : 14,
                color: Colors.brown.shade800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusControls(String orderId, String currentStatus) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (currentStatus != 'preparing' && currentStatus != 'completed' && currentStatus != 'cancelled')
          _buildStatusButton(
            orderId,
            'preparing',
            'Mark Preparing',
            _CoffeePalette.midBrown,
            Icons.coffee_maker,
          ),
        if (currentStatus != 'completed' && currentStatus != 'cancelled')
          _buildStatusButton(
            orderId,
            'completed',
            'Mark Completed',
            _CoffeePalette.darkBrown,
            Icons.check_circle,
          ),
        if (currentStatus != 'cancelled')
          _buildStatusButton(
            orderId,
            'cancelled',
            'Cancel Order',
            _CoffeePalette.charcoal,
            Icons.cancel,
            requiresConfirmation: true,
          ),
      ],
    );
  }

  Widget _buildStatusButton(
    String orderId,
    String newStatus,
    String label,
    Color color,
    IconData icon, {
    bool requiresConfirmation = false,
  }) {
    return ElevatedButton.icon(
      onPressed: () => _updateStatus(orderId, newStatus, requiresConfirmation),
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Future<void> _updateStatus(String orderId, String newStatus, bool requiresConfirmation) async {
    if (requiresConfirmation) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Cancel Order?'),
          content: const Text(
            'Are you sure you want to cancel this order? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No, Keep It'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _CoffeePalette.charcoal,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes, Cancel'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    try {
      final adminEmail = FirebaseAuth.instance.currentUser?.email ?? 'unknown';

      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminEmail,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order status updated to ${newStatus[0].toUpperCase()}${newStatus.substring(1)}'),
          backgroundColor: _CoffeePalette.darkBrown,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $e'),
          backgroundColor: _CoffeePalette.charcoal,
        ),
      );
    }
  }

  void _showOrderDetailSheet(String orderId, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFFF8F0),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            child: _buildOrderDetailContent(orderId, data),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyDetailPanel() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFFFFF8F0),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 64, color: Colors.brown.shade300),
            const SizedBox(height: 16),
            Text(
              'Select an order',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.brown.shade700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Click on an order to view details',
              style: TextStyle(color: Colors.brown.shade400),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({required bool hasAnyOrders}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasAnyOrders ? Icons.filter_list_off : Icons.receipt_long,
            size: 80,
            color: Colors.brown.shade300,
          ),
          const SizedBox(height: 24),
          Text(
            hasAnyOrders ? 'No orders match your filters' : 'No orders yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.brown.shade900,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            hasAnyOrders
                ? 'Try adjusting your filters to see more orders.'
                : 'Orders will appear here when customers place them.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.brown.shade500,
                ),
          ),
          if (hasAnyOrders) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                setState(() {
                  _selectedStatus = null;
                  _dateFilter = 'all';
                  _searchQuery = '';
                  _searchController.clear();
                });
              },
              child: const Text('Clear all filters'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState() {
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
              'Failed to load orders',
              style: TextStyle(color: _CoffeePalette.darkBrown),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final d = date.toLocal();
    return '${d.month}/${d.day}/${d.year} ${d.hour}:${d.minute.toString().padLeft(2, '0')}';
  }
}
