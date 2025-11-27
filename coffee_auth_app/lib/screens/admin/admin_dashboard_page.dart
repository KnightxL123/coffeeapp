import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../widgets/skeleton_loaders.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  String _dateFilter = 'all'; // all, 7d, 30d
  String? _selectedUserId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 1000;
          
          if (isWide && _selectedUserId != null) {
            return _buildWideLayoutWithUserDetail();
          }
          
          return _buildMainDashboard();
        },
      ),
    );
  }

  Widget _buildWideLayoutWithUserDetail() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _buildMainDashboard(),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 2,
          child: _buildUserDetail(_selectedUserId!),
        ),
      ],
    );
  }

  Widget _buildMainDashboard() {
    return CustomScrollView(
      slivers: [
        // Header
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildHeader(),
          ),
        ),

        // Date filter
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildDateFilter(),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 16)),

        // Summary Cards with filtered data
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSummaryCards(),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Orders per day chart
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildOrdersPerDayChart(),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Content sections
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 900;
                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildRecentOrders()),
                      const SizedBox(width: 16),
                      Expanded(child: _buildTopProducts()),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      _buildRecentOrders(),
                      const SizedBox(height: 16),
                      _buildTopProducts(),
                    ],
                  );
                }
              },
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Users table with management
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildUsersTable(),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 80)),
      ],
    );
  }

  List<QueryDocumentSnapshot> _filterOrdersByDate(List<QueryDocumentSnapshot> orders) {
    if (_dateFilter == 'all') return orders;

    final now = DateTime.now();
    DateTime cutoff;

    switch (_dateFilter) {
      case '7d':
        cutoff = now.subtract(const Duration(days: 7));
        break;
      case '30d':
        cutoff = now.subtract(const Duration(days: 30));
        break;
      default:
        return orders;
    }

    return orders.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) return false;
      return timestamp.toDate().isAfter(cutoff);
    }).toList();
  }

  Widget _buildHeader() {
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.dashboard, color: Colors.brown[700], size: 28),
                    const SizedBox(width: 12),
                    const Text(
                      'Admin Dashboard',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Overview of users, orders, and products.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // Export buttons
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Export Orders CSV',
                onPressed: _exportOrdersCSV,
              ),
              IconButton(
                icon: const Icon(Icons.people_alt),
                tooltip: 'Export Users CSV',
                onPressed: _exportUsersCSV,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateFilter() {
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
      child: Row(
        children: [
          Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            'Date Range:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 8,
              children: [
                _buildDateChip('All Time', 'all'),
                _buildDateChip('Last 7 Days', '7d'),
                _buildDateChip('Last 30 Days', '30d'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateChip(String label, String value) {
    final isSelected = _dateFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _dateFilter = value;
        });
      },
      selectedColor: Colors.brown[300],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.grey[700],
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildSummaryCardsSkeleton() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1024;
        
        if (isMobile) {
          return Column(
            children: List.generate(6, (i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SkeletonLoaders.summaryCard(),
            )),
          );
        } else if (isTablet) {
          return Column(
            children: List.generate(3, (i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(child: SkeletonLoaders.summaryCard()),
                  const SizedBox(width: 12),
                  Expanded(child: SkeletonLoaders.summaryCard()),
                ],
              ),
            )),
          );
        } else {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: SkeletonLoaders.summaryCard()),
                  const SizedBox(width: 12),
                  Expanded(child: SkeletonLoaders.summaryCard()),
                  const SizedBox(width: 12),
                  Expanded(child: SkeletonLoaders.summaryCard()),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: SkeletonLoaders.summaryCard()),
                  const SizedBox(width: 12),
                  Expanded(child: SkeletonLoaders.summaryCard()),
                  const SizedBox(width: 12),
                  Expanded(child: SkeletonLoaders.summaryCard()),
                ],
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildSummaryCards() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, usersSnapshot) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('orders')
              .orderBy('timestamp', descending: true)
              .snapshots(),
          builder: (context, ordersSnapshot) {
            // Show skeleton while loading
            if (usersSnapshot.connectionState == ConnectionState.waiting ||
                ordersSnapshot.connectionState == ConnectionState.waiting) {
              return _buildSummaryCardsSkeleton();
            }

            final totalUsers = usersSnapshot.data?.docs.length ?? 0;
            final adminUsers = usersSnapshot.data?.docs
                    .where((doc) => doc.data() != null && (doc.data() as Map)['isAdmin'] == true)
                    .length ??
                0;

            final allOrders = ordersSnapshot.data?.docs ?? [];
            final filteredOrders = _filterOrdersByDate(allOrders);
            
            final totalOrders = filteredOrders.length;
            double totalRevenue = 0;
            for (final doc in filteredOrders) {
              final data = doc.data() as Map<String, dynamic>?;
              totalRevenue += (data?['totalPrice'] as num?)?.toDouble() ?? 0.0;
            }

            final aov = totalOrders > 0 ? totalRevenue / totalOrders : 0.0;

            // Calculate repeat customers
            final userOrderCounts = <String, int>{};
            for (final doc in filteredOrders) {
              final data = doc.data() as Map<String, dynamic>;
              final uid = data['userId'] as String? ?? '';
              if (uid.isNotEmpty) {
                userOrderCounts[uid] = (userOrderCounts[uid] ?? 0) + 1;
              }
            }
            final repeatCustomers = userOrderCounts.values.where((c) => c >= 2).length;
            final uniqueCustomers = userOrderCounts.keys.length;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;
                final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1024;
                
                // Mobile: single column
                if (isMobile) {
                  return Column(
                    children: [
                      _buildSummaryCard('Total Users', '$totalUsers', Icons.people, Colors.blue),
                      const SizedBox(height: 12),
                      _buildSummaryCard('Admins', '$adminUsers', Icons.admin_panel_settings, Colors.purple),
                      const SizedBox(height: 12),
                      _buildSummaryCard('Orders', '$totalOrders', Icons.receipt_long, Colors.orange),
                      const SizedBox(height: 12),
                      _buildSummaryCard('Revenue', '\$${totalRevenue.toStringAsFixed(2)}', Icons.attach_money, Colors.green),
                      const SizedBox(height: 12),
                      _buildSummaryCard('AOV', '\$${aov.toStringAsFixed(2)}', Icons.shopping_cart, Colors.teal),
                      const SizedBox(height: 12),
                      _buildSummaryCard('Repeat', '$repeatCustomers/$uniqueCustomers', Icons.repeat, Colors.indigo),
                    ],
                  );
                }
                
                // Tablet: 2 columns
                if (isTablet) {
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard('Total Users', '$totalUsers', Icons.people, Colors.blue)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSummaryCard('Admins', '$adminUsers', Icons.admin_panel_settings, Colors.purple)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard('Orders', '$totalOrders', Icons.receipt_long, Colors.orange)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSummaryCard('Revenue', '\$${totalRevenue.toStringAsFixed(2)}', Icons.attach_money, Colors.green)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard('AOV', '\$${aov.toStringAsFixed(2)}', Icons.shopping_cart, Colors.teal)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSummaryCard('Repeat', '$repeatCustomers/$uniqueCustomers', Icons.repeat, Colors.indigo)),
                        ],
                      ),
                    ],
                  );
                }
                
                // Desktop: 3 columns
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildSummaryCard('Total Users', '$totalUsers', Icons.people, Colors.blue)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildSummaryCard('Admins', '$adminUsers', Icons.admin_panel_settings, Colors.purple)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildSummaryCard('Total Orders', '$totalOrders', Icons.receipt_long, Colors.orange)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _buildSummaryCard('Revenue', '\$${totalRevenue.toStringAsFixed(2)}', Icons.attach_money, Colors.green)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildSummaryCard('Avg Order', '\$${aov.toStringAsFixed(2)}', Icons.shopping_cart, Colors.teal)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildSummaryCard('Repeat Customers', '$repeatCustomers / $uniqueCustomers', Icons.repeat, Colors.indigo)),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 32),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSkeleton() {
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
              SkeletonLoaders.circle(size: 24),
              const SizedBox(width: 8),
              SkeletonLoaders.line(widthFraction: 0.3, height: 18),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(5, (i) => SkeletonLoaders.chartBar(barWidth: 80.0 + (i * 20))),
        ],
      ),
    );
  }

  Widget _buildOrdersPerDayChart() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildChartSkeleton();
        }

        if (snapshot.hasError) {
          return _buildErrorCard('Failed to load orders');
        }

        final allOrders = snapshot.data?.docs ?? [];
        final filteredOrders = _filterOrdersByDate(allOrders);

        // Group by day
        final byDay = <String, _DayStat>{};
        for (final doc in filteredOrders) {
          final data = doc.data() as Map<String, dynamic>;
          final timestamp = data['timestamp'] as Timestamp?;
          if (timestamp == null) continue;

          final date = timestamp.toDate();
          final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          
          if (!byDay.containsKey(key)) {
            byDay[key] = _DayStat(date: date);
          }
          byDay[key]!.orderCount++;
          byDay[key]!.revenue += (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
        }

        final sortedDays = byDay.values.toList()
          ..sort((a, b) => a.date.compareTo(b.date));

        final maxOrders = sortedDays.isEmpty ? 1 : sortedDays.map((d) => d.orderCount).reduce((a, b) => a > b ? a : b);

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
                  Icon(Icons.bar_chart, color: Colors.brown[700]),
                  const SizedBox(width: 8),
                  const Text(
                    'Orders Per Day',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (sortedDays.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.bar_chart_outlined, size: 48, color: Colors.brown[300]),
                      const SizedBox(height: 12),
                      const Text(
                        'No orders in this period',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Try expanding the date range above.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final maxBarWidth = (constraints.maxWidth - 180).clamp(50.0, 300.0);
                    return Column(
                      children: sortedDays.map((stat) {
                        final barWidth = (stat.orderCount / maxOrders) * maxBarWidth;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 60,
                                child: Text(
                                  '${stat.date.month}/${stat.date.day}',
                                  style: TextStyle(
                                    fontSize: 13,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                height: 24,
                                width: barWidth,
                                decoration: BoxDecoration(
                                  color: Colors.brown[400],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${stat.orderCount} orders',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '\$${stat.revenue.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionSkeleton() {
    return SkeletonLoaders.section(title: '', itemCount: 3);
  }

  Widget _buildRecentOrders() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('timestamp', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildSectionSkeleton();
        }

        if (snapshot.hasError) {
          return _buildErrorCard('Failed to load orders');
        }

        final allOrders = snapshot.data?.docs ?? [];
        final filteredOrders = _filterOrdersByDate(allOrders);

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
                  Icon(Icons.receipt_long, color: Colors.brown[700]),
                  const SizedBox(width: 8),
                  const Text(
                    'Recent Orders',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (filteredOrders.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 48, color: Colors.brown[300]),
                      const SizedBox(height: 12),
                      const Text(
                        'No recent orders',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Orders will appear here when customers place them.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ...filteredOrders.take(5).map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final userName = data['userName'] as String? ?? 'Unknown';
                  final totalPrice = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
                  final items = data['items'] as List? ?? [];
                  final timestamp = data['timestamp'] as Timestamp?;
                  final date = timestamp?.toDate();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.brown.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  userName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '\$${totalPrice.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green[700],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${items.length} items',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              if (date != null)
                                Text(
                                  '${date.month}/${date.day}/${date.year}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopProducts() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildSectionSkeleton();
        }

        if (snapshot.hasError) {
          return _buildErrorCard('Failed to load products');
        }

        final allOrders = snapshot.data?.docs ?? [];
        final filteredOrders = _filterOrdersByDate(allOrders);

        // Aggregate product stats
        final productStats = <String, _ProductStat>{};

        for (final doc in filteredOrders) {
          final data = doc.data() as Map<String, dynamic>?;
          final items = data?['items'] as List? ?? [];

          for (final item in items) {
            if (item is! Map) continue;
            final name = item['name'] as String? ?? 'Unknown';
            final quantity = (item['quantity'] as num?)?.toInt() ?? 1;
            final price = (item['price'] as num?)?.toDouble() ?? 0.0;

            if (!productStats.containsKey(name)) {
              productStats[name] = _ProductStat(name: name);
            }
            productStats[name]!.totalQuantity += quantity;
            productStats[name]!.totalRevenue += price * quantity;
          }
        }

        final topProducts = productStats.values.toList()
          ..sort((a, b) => b.totalQuantity.compareTo(a.totalQuantity));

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
                  Icon(Icons.trending_up, color: Colors.brown[700]),
                  const SizedBox(width: 8),
                  const Text(
                    'Top Products',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (topProducts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.trending_up_outlined, size: 48, color: Colors.brown[300]),
                      const SizedBox(height: 12),
                      const Text(
                        'No sales data yet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Best sellers will appear once orders come in.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ...topProducts.take(5).map((stat) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.brown.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stat.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${stat.totalQuantity} sold',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '\$${stat.totalRevenue.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUsersTableSkeleton() {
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
              SkeletonLoaders.circle(size: 24),
              const SizedBox(width: 8),
              SkeletonLoaders.line(widthFraction: 0.3, height: 18),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(5, (i) => SkeletonLoaders.tableRow()),
        ],
      ),
    );
  }

  Widget _buildUsersTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').limit(50).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildUsersTableSkeleton();
        }

        if (snapshot.hasError) {
          return _buildErrorCard('Failed to load users');
        }

        final users = snapshot.data?.docs ?? [];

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
                  Icon(Icons.people, color: Colors.brown[700]),
                  const SizedBox(width: 8),
                  const Text(
                    'Registered Users',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (users.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.people_outline, size: 48, color: Colors.brown[300]),
                      const SizedBox(height: 12),
                      const Text(
                        'No users yet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Users will appear here after registration.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(Colors.brown.shade50),
                    columns: const [
                      DataColumn(label: Text('Email', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Name', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Role', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: users.map((doc) {
                      final data = doc.data() as Map<String, dynamic>?;
                      final userId = doc.id;
                      final email = data?['email'] as String? ?? 'N/A';
                      final name = data?['displayName'] as String? ?? data?['name'] as String? ?? 'N/A';
                      final isAdmin = data?['isAdmin'] as bool? ?? false;
                      final isDisabled = data?['isDisabled'] as bool? ?? false;

                      return DataRow(
                        cells: [
                          DataCell(Text(email)),
                          DataCell(Text(name)),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isAdmin ? Colors.purple.shade100 : Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isAdmin ? 'Admin' : 'User',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isAdmin ? Colors.purple.shade700 : Colors.blue.shade700,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDisabled ? Colors.red.shade100 : Colors.green.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isDisabled ? 'Disabled' : 'Active',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDisabled ? Colors.red.shade700 : Colors.green.shade700,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            IconButton(
                              icon: const Icon(Icons.visibility, size: 20),
                              tooltip: 'View Details',
                              onPressed: () => _showUserDetail(userId),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showUserDetail(String userId) {
    if (MediaQuery.of(context).size.width >= 1000) {
      setState(() {
        _selectedUserId = userId;
      });
    } else {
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
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SingleChildScrollView(
              controller: scrollController,
              child: _buildUserDetailContent(userId),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildUserDetail(String userId) {
    return Container(
      color: Colors.grey.shade50,
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Close button
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'User Details',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        _selectedUserId = null;
                      });
                    },
                  ),
                ],
              ),
            ),
            _buildUserDetailContent(userId),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _fetchUserDetails(String userId) async {
    // Fetch user data
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();

    // Fetch orders without orderBy to avoid composite index requirement
    // Then sort in memory
    final ordersQuery = await FirebaseFirestore.instance
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .get();

    // Sort orders by timestamp descending in memory
    final orderDocs = ordersQuery.docs.toList();
    orderDocs.sort((a, b) {
      final aTime = (a.data()['timestamp'] as Timestamp?)?.toDate() ?? DateTime(1970);
      final bTime = (b.data()['timestamp'] as Timestamp?)?.toDate() ?? DateTime(1970);
      return bTime.compareTo(aTime); // descending
    });

    return {
      'user': userDoc,
      'orders': orderDocs.take(20).toList(),
    };
  }

  Widget _buildUserDetailContent(String userId) {
    // Use FutureBuilder for one-time fetch to avoid continuous stream rebuilds
    return FutureBuilder<Map<String, dynamic>>(
      future: _fetchUserDetails(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Padding(
            padding: const EdgeInsets.all(48),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Failed to load user details',
                    style: TextStyle(color: Colors.red[700]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error?.toString() ?? 'Unknown error',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        // Force rebuild to retry
                      });
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final userDoc = snapshot.data!['user'] as DocumentSnapshot;
        final orderDocs = snapshot.data!['orders'] as List<QueryDocumentSnapshot>;

        final userData = userDoc.data() as Map<String, dynamic>?;
        final email = userData?['email'] as String? ?? 'N/A';
        final name = userData?['displayName'] as String? ?? userData?['name'] as String? ?? 'N/A';
        final phone = userData?['phone'] as String? ?? 'N/A';
        final isAdmin = userData?['isAdmin'] as bool? ?? false;
        final isDisabled = userData?['isDisabled'] as bool? ?? false;

        final userOrders = orderDocs;
        final ordersCount = userOrders.length;
        double totalSpend = 0;
        DateTime? lastOrderDate;

        for (final doc in userOrders) {
          final data = doc.data() as Map<String, dynamic>;
          totalSpend += (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
          final timestamp = data['timestamp'] as Timestamp?;
          if (timestamp != null) {
            final date = timestamp.toDate();
            if (lastOrderDate == null || date.isAfter(lastOrderDate)) {
              lastOrderDate = date;
            }
          }
        }

        return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Basic info
                  _buildDetailSection(
                    'User Information',
                    Icons.person,
                    [
                      _buildDetailRow('Name', name),
                      _buildDetailRow('Email', email),
                      _buildDetailRow('Phone', phone),
                      _buildDetailRow('User ID', userId.substring(0, 12) + '...'),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Order stats
                  _buildDetailSection(
                    'Order Statistics',
                    Icons.shopping_bag,
                    [
                      _buildDetailRow('Total Orders', '$ordersCount'),
                      _buildDetailRow(
                        'Total Spent',
                        '\$${totalSpend.toStringAsFixed(2)}',
                        valueStyle: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                          fontSize: 16,
                        ),
                      ),
                      _buildDetailRow(
                        'Last Order',
                        lastOrderDate != null
                            ? '${lastOrderDate.month}/${lastOrderDate.day}/${lastOrderDate.year}'
                            : 'Never',
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Admin controls
                  _buildDetailSection(
                    'Admin Controls',
                    Icons.admin_panel_settings,
                    [
                      SwitchListTile(
                        title: const Text('Admin Privileges'),
                        subtitle: const Text('Grant or revoke admin access'),
                        value: isAdmin,
                        onChanged: (value) => _toggleAdmin(userId, value),
                      ),
                      SwitchListTile(
                        title: const Text('Disable User'),
                        subtitle: const Text('Prevent orders and access'),
                        value: isDisabled,
                        onChanged: (value) => _toggleDisabled(userId, value),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Recent orders
                  if (userOrders.isNotEmpty) ...[
                    const Text(
                      'Recent Orders',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...userOrders.take(5).map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final totalPrice = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
                      final timestamp = data['timestamp'] as Timestamp?;
                      final date = timestamp?.toDate();
                      final items = data['items'] as List? ?? [];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.brown.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${items.length} items',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (date != null)
                                    Text(
                                      '${date.month}/${date.day}/${date.year}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '\$${totalPrice.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green[700],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            );
      },
    );
  }

  Widget _buildDetailSection(String title, IconData icon, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.brown[700]),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {TextStyle? valueStyle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: valueStyle ??
                const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleAdmin(String userId, bool newValue) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(newValue ? 'Grant Admin Access?' : 'Revoke Admin Access?'),
        content: Text(
          newValue
              ? 'This will give the user full admin privileges.'
              : 'This will remove admin privileges from the user.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: newValue ? Colors.purple : Colors.orange,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'isAdmin': newValue});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newValue ? 'Admin access granted' : 'Admin access revoked'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update user role'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleDisabled(String userId, bool newValue) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(newValue ? 'Disable User?' : 'Enable User?'),
        content: Text(
          newValue
              ? 'This will prevent the user from placing orders and accessing the app.'
              : 'This will restore the user\'s access.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: newValue ? Colors.red : Colors.green,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'isDisabled': newValue});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newValue ? 'User disabled' : 'User enabled'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update user status'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _exportOrdersCSV() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('orders')
          .orderBy('timestamp', descending: true)
          .limit(500)
          .get();

      final csv = StringBuffer();
      csv.writeln('OrderID,UserID,UserName,UserEmail,Status,TotalPrice,Timestamp,ItemCount');

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final orderId = doc.id;
        final userId = data['userId'] ?? '';
        final userName = (data['userName'] ?? '').toString().replaceAll(',', ';');
        final userEmail = (data['userEmail'] ?? '').toString().replaceAll(',', ';');
        final status = data['status'] ?? 'pending';
        final totalPrice = data['totalPrice'] ?? 0;
        final timestamp = (data['timestamp'] as Timestamp?)?.toDate().toString() ?? '';
        final itemCount = (data['items'] as List?)?.length ?? 0;

        csv.writeln('$orderId,$userId,$userName,$userEmail,$status,$totalPrice,$timestamp,$itemCount');
      }

      await Clipboard.setData(ClipboardData(text: csv.toString()));
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Orders CSV copied to clipboard!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to export orders'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _exportUsersCSV() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      final csv = StringBuffer();
      csv.writeln('UserID,Email,Name,Phone,IsAdmin,IsDisabled,CreatedAt');

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final userId = doc.id;
        final email = (data['email'] ?? '').toString().replaceAll(',', ';');
        final name = ((data['displayName'] ?? data['name']) ?? '').toString().replaceAll(',', ';');
        final phone = (data['phone'] ?? '').toString().replaceAll(',', ';');
        final isAdmin = data['isAdmin'] ?? false;
        final isDisabled = data['isDisabled'] ?? false;
        final createdAt = (data['createdAt'] as Timestamp?)?.toDate().toString() ?? '';

        csv.writeln('$userId,$email,$name,$phone,$isAdmin,$isDisabled,$createdAt');
      }

      await Clipboard.setData(ClipboardData(text: csv.toString()));
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Users CSV copied to clipboard!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to export users'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildErrorCard(String message) {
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
      child: Center(
        child: Text(
          message,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }
}

class _ProductStat {
  final String name;
  int totalQuantity = 0;
  double totalRevenue = 0.0;

  _ProductStat({required this.name});
}

class _DayStat {
  final DateTime date;
  int orderCount = 0;
  double revenue = 0.0;

  _DayStat({required this.date});
}
