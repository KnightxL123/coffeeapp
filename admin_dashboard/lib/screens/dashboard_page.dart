import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/coffee_hover_card.dart';

/// Neutral coffee palette constants (no red/green)
class CoffeePalette {
  static const Color amber = Color(0xFFD7B68A);
  static const Color lightAmber = Color(0xFFF5E6D3);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color midBrown = Color(0xFF6D4C41);
  static const Color lightBrown = Color(0xFF8D6E63);
  static const Color greyBrown = Color(0xFF795548);
  static const Color cream = Color(0xFFFFF8F0);
  static const Color charcoal = Color(0xFF3E2723);
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));
    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(context),
          const SizedBox(height: 24),

          // Main metrics - Orders & Users streams
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('orders').snapshots(),
            builder: (context, ordersSnapshot) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance.collection('users').snapshots(),
                builder: (context, usersSnapshot) {
                  if (ordersSnapshot.connectionState == ConnectionState.waiting ||
                      usersSnapshot.connectionState == ConnectionState.waiting) {
                    return _buildLoadingState();
                  }

                  if (ordersSnapshot.hasError || usersSnapshot.hasError) {
                    return _buildErrorState();
                  }

                  final orders = ordersSnapshot.data?.docs ?? [];
                  final users = usersSnapshot.data?.docs ?? [];

                  // Calculate metrics
                  final metrics = _calculateMetrics(orders, users, thirtyDaysAgo);
                  final dailyData = _calculateDailyData(orders, sevenDaysAgo);
                  final topProducts = _calculateTopProducts(orders);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Summary cards
                      _buildSummaryCards(context, metrics),
                      const SizedBox(height: 24),

                      // Order status breakdown
                      _buildOrderStatusSection(context, metrics),
                      const SizedBox(height: 24),

                      // Two column layout for trend and top products
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth >= 800) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: _buildTrendSection(context, dailyData)),
                                const SizedBox(width: 24),
                                Expanded(child: _buildTopProductsSection(context, topProducts)),
                              ],
                            );
                          } else {
                            return Column(
                              children: [
                                _buildTrendSection(context, dailyData),
                                const SizedBox(height: 24),
                                _buildTopProductsSection(context, topProducts),
                              ],
                            );
                          }
                        },
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Dashboard',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: CoffeePalette.darkBrown,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: CoffeePalette.amber.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'v2.0 - Hover Fixed',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: CoffeePalette.darkBrown,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Overview of your coffee shop performance',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.brown.shade500,
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(48.0),
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48.0),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: CoffeePalette.lightAmber,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: CoffeePalette.darkBrown),
              const SizedBox(height: 16),
              Text(
                'Failed to load analytics data',
                style: TextStyle(color: CoffeePalette.darkBrown),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _calculateMetrics(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
    DateTime cutoffDate,
  ) {
    // Order metrics
    int pendingCount = 0;
    int preparingCount = 0;
    int completedCount = 0;
    int cancelledCount = 0;
    double totalRevenue = 0;
    int recentOrders = 0;
    double recentRevenue = 0;

    for (final doc in orders) {
      final data = doc.data();
      final status = data['status'] as String? ?? 'pending';
      final totalPrice = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
      final timestamp = data['timestamp'];
      final orderDate = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();

      switch (status) {
        case 'pending':
          pendingCount++;
          break;
        case 'preparing':
          preparingCount++;
          break;
        case 'completed':
          completedCount++;
          totalRevenue += totalPrice;
          break;
        case 'cancelled':
          cancelledCount++;
          break;
      }

      // Recent orders (last 30 days)
      if (orderDate.isAfter(cutoffDate)) {
        recentOrders++;
        if (status == 'completed') {
          recentRevenue += totalPrice;
        }
      }
    }

    // User metrics
    int totalUsers = users.length;
    int activeUsers = 0;
    int disabledUsers = 0;
    int adminCount = 0;

    for (final doc in users) {
      final data = doc.data();
      final isDisabled = data['isDisabled'] as bool? ?? false;
      final isAdmin = data['isAdmin'] as bool? ?? false;

      if (isDisabled) {
        disabledUsers++;
      } else {
        activeUsers++;
      }

      if (isAdmin) {
        adminCount++;
      }
    }

    final aov = completedCount > 0 ? totalRevenue / completedCount : 0.0;

    return {
      'totalRevenue': totalRevenue,
      'recentRevenue': recentRevenue,
      'completedCount': completedCount,
      'pendingCount': pendingCount,
      'preparingCount': preparingCount,
      'cancelledCount': cancelledCount,
      'totalOrders': orders.length,
      'recentOrders': recentOrders,
      'aov': aov,
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'disabledUsers': disabledUsers,
      'adminCount': adminCount,
    };
  }

  List<Map<String, dynamic>> _calculateDailyData(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
    DateTime cutoffDate,
  ) {
    // Group orders by day for last 7 days
    final Map<String, int> ordersByDay = {};
    final Map<String, double> revenueByDay = {};

    // Initialize last 7 days
    for (int i = 6; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final key = '${date.month}/${date.day}';
      ordersByDay[key] = 0;
      revenueByDay[key] = 0;
    }

    for (final doc in orders) {
      final data = doc.data();
      final timestamp = data['timestamp'];
      final orderDate = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();
      final totalPrice = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
      final status = data['status'] as String? ?? 'pending';

      if (orderDate.isAfter(cutoffDate)) {
        final key = '${orderDate.month}/${orderDate.day}';
        if (ordersByDay.containsKey(key)) {
          ordersByDay[key] = (ordersByDay[key] ?? 0) + 1;
          if (status == 'completed') {
            revenueByDay[key] = (revenueByDay[key] ?? 0) + totalPrice;
          }
        }
      }
    }

    return ordersByDay.entries.map((e) {
      return {
        'date': e.key,
        'orders': e.value,
        'revenue': revenueByDay[e.key] ?? 0.0,
      };
    }).toList();
  }

  List<Map<String, dynamic>> _calculateTopProducts(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
  ) {
    final Map<String, int> productCounts = {};

    for (final doc in orders) {
      final data = doc.data();
      final items = data['items'] as List? ?? [];

      for (final item in items) {
        if (item is Map<String, dynamic>) {
          final name = item['name'] as String? ?? 'Unknown';
          final quantity = item['quantity'] as int? ?? 1;
          productCounts[name] = (productCounts[name] ?? 0) + quantity;
        }
      }
    }

    final sorted = productCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(5).map((e) => {'name': e.key, 'count': e.value}).toList();
  }

  Widget _buildSummaryCards(BuildContext context, Map<String, dynamic> metrics) {
    final cards = [
      {
        'icon': Icons.attach_money,
        'title': 'Total Revenue',
        'value': '\$${(metrics['totalRevenue'] as double).toStringAsFixed(2)}',
        'subtitle': 'From ${metrics['completedCount']} completed orders',
      },
      {
        'icon': Icons.receipt_long,
        'title': 'Total Orders',
        'value': '${metrics['totalOrders']}',
        'subtitle': '${metrics['recentOrders']} in last 30 days',
      },
      {
        'icon': Icons.shopping_cart,
        'title': 'Avg Order Value',
        'value': '\$${(metrics['aov'] as double).toStringAsFixed(2)}',
        'subtitle': 'Per completed order',
      },
      {
        'icon': Icons.people,
        'title': 'Total Users',
        'value': '${metrics['totalUsers']}',
        'subtitle': '${metrics['activeUsers']} active, ${metrics['adminCount']} admins',
      },
    ];

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: cards.asMap().entries.map((entry) {
        final index = entry.key;
        final card = entry.value;
        return _buildMetricCard(
          context,
          index: index,
          icon: card['icon'] as IconData,
          title: card['title'] as String,
          value: card['value'] as String,
          subtitle: card['subtitle'] as String,
        );
      }).toList(),
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return SizedBox(
      width: 220,
      child: CoffeeHoverCard(
        baseColor: CoffeePalette.cream,
        hoverColor: CoffeePalette.lightAmber,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CoffeePalette.amber.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: CoffeePalette.darkBrown, size: 24),
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: CoffeePalette.darkBrown,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: CoffeePalette.midBrown,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: CoffeePalette.lightBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderStatusSection(BuildContext context, Map<String, dynamic> metrics) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: CoffeePalette.cream,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order Status Breakdown',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: CoffeePalette.darkBrown,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                _buildStatusItem('Pending', metrics['pendingCount'], CoffeePalette.amber),
                _buildStatusItem('Preparing', metrics['preparingCount'], CoffeePalette.midBrown),
                _buildStatusItem('Completed', metrics['completedCount'], CoffeePalette.darkBrown),
                _buildStatusItem('Cancelled', metrics['cancelledCount'], CoffeePalette.greyBrown),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusItem(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(color: CoffeePalette.midBrown),
        ),
        Text(
          '$count',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: CoffeePalette.darkBrown,
          ),
        ),
      ],
    );
  }

  Widget _buildTrendSection(BuildContext context, List<Map<String, dynamic>> dailyData) {
    final maxOrders = dailyData.fold<int>(
      1,
      (max, item) => (item['orders'] as int) > max ? (item['orders'] as int) : max,
    );

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFFFFF8F0),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Orders (Last 7 Days)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.brown.shade900,
                  ),
            ),
            const SizedBox(height: 20),
            ...dailyData.map((data) {
              final orders = data['orders'] as int;
              final barWidth = maxOrders > 0 ? (orders / maxOrders) : 0.0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 50,
                      child: Text(
                        data['date'] as String,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.brown.shade600,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Container(
                            height: 24,
                            decoration: BoxDecoration(
                              color: Colors.brown.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: barWidth,
                            child: Container(
                              height: 24,
                              decoration: BoxDecoration(
                                color: Colors.brown.shade400,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 30,
                      child: Text(
                        '$orders',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.brown.shade800,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTopProductsSection(BuildContext context, List<Map<String, dynamic>> topProducts) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: CoffeePalette.cream,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Products',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: CoffeePalette.darkBrown,
                  ),
            ),
            const SizedBox(height: 16),
            if (topProducts.isEmpty)
              Text(
                'No orders yet',
                style: TextStyle(color: CoffeePalette.lightBrown),
              )
            else
              ...topProducts.asMap().entries.map((entry) {
                final index = entry.key;
                final product = entry.value;
                final name = product['name'] as String;
                final count = product['count'] as int;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: index == 0
                              ? CoffeePalette.amber
                              : index == 1
                                  ? CoffeePalette.lightBrown
                                  : index == 2
                                      ? CoffeePalette.midBrown
                                      : Colors.brown.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: index < 3 ? Colors.white : CoffeePalette.midBrown,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: CoffeePalette.darkBrown,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: CoffeePalette.amber.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$count sold',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: CoffeePalette.darkBrown,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
