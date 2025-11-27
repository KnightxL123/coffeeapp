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

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  String? _roleFilter; // null = All, 'admin', 'customer'
  String? _statusFilter; // null = All, 'active', 'disabled'
  String _searchQuery = '';
  String? _selectedUserId;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Apply filters to users list
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _applyFilters(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
  ) {
    var filtered = users;

    // Role filter
    if (_roleFilter != null) {
      filtered = filtered.where((doc) {
        final data = doc.data();
        final isAdmin = data['isAdmin'] as bool? ?? false;
        if (_roleFilter == 'admin') return isAdmin;
        if (_roleFilter == 'customer') return !isAdmin;
        return true;
      }).toList();
    }

    // Status filter
    if (_statusFilter != null) {
      filtered = filtered.where((doc) {
        final data = doc.data();
        final isDisabled = data['isDisabled'] as bool? ?? false;
        if (_statusFilter == 'active') return !isDisabled;
        if (_statusFilter == 'disabled') return isDisabled;
        return true;
      }).toList();
    }

    // Text search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((doc) {
        final data = doc.data();
        final email = (data['email'] as String? ?? '').toLowerCase();
        final name = (data['name'] as String? ?? '').toLowerCase();
        final uid = doc.id.toLowerCase();
        return email.contains(query) || name.contains(query) || uid.contains(query);
      }).toList();
    }

    return filtered;
  }

  /// Count total admins in the system
  Future<int> _countAdmins() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('isAdmin', isEqualTo: true)
        .get();
    return snapshot.docs.length;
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
                  .collection('users')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _buildErrorState();
                }

                final allUsers = snapshot.data?.docs ?? [];
                final filteredUsers = _applyFilters(allUsers);

                if (allUsers.isEmpty) {
                  return _buildEmptyState(hasAnyUsers: false);
                }

                if (filteredUsers.isEmpty) {
                  return _buildEmptyState(hasAnyUsers: true);
                }

                if (isWideScreen) {
                  return _buildWideLayout(filteredUsers);
                } else {
                  return _buildNarrowLayout(filteredUsers);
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
          'Users',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.brown.shade900,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Manage user accounts, status, and admin roles',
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
                  hintText: 'Search by email, name, or user ID...',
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

            // Role filter
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Role:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.brown.shade700,
                  ),
                ),
                _buildFilterChip('All', null, isRole: true),
                _buildFilterChip('Admins', 'admin', isRole: true),
                _buildFilterChip('Customers', 'customer', isRole: true),
              ],
            ),
            const SizedBox(height: 12),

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
                _buildFilterChip('All', null, isRole: false),
                _buildFilterChip('Active', 'active', isRole: false),
                _buildFilterChip('Disabled', 'disabled', isRole: false),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String? value, {required bool isRole}) {
    final isSelected = isRole ? _roleFilter == value : _statusFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          if (isRole) {
            _roleFilter = selected ? value : null;
          } else {
            _statusFilter = selected ? value : null;
          }
        });
      },
      selectedColor: Colors.brown.shade400,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.brown.shade700,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildWideLayout(List<QueryDocumentSnapshot<Map<String, dynamic>>> users) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left: Users list
        Expanded(
          flex: 3,
          child: _buildUsersList(users),
        ),
        const SizedBox(width: 24),
        // Right: User detail
        Expanded(
          flex: 2,
          child: _selectedUserId != null
              ? _buildUserDetailPanel(_selectedUserId!, users)
              : _buildEmptyDetailPanel(),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout(List<QueryDocumentSnapshot<Map<String, dynamic>>> users) {
    return _buildUsersList(users);
  }

  Widget _buildUsersList(List<QueryDocumentSnapshot<Map<String, dynamic>>> users) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFFFFF8F0),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final doc = users[index];
          final data = doc.data();
          final isSelected = doc.id == _selectedUserId;
          return _buildUserCard(doc.id, data, isSelected);
        },
      ),
    );
  }

  Widget _buildUserCard(String uid, Map<String, dynamic> data, bool isSelected) {
    final email = data['email'] as String? ?? 'No email';
    final name = data['name'] as String? ?? '';
    final isAdmin = data['isAdmin'] as bool? ?? false;
    final isDisabled = data['isDisabled'] as bool? ?? false;
    final createdAt = data['createdAt'];
    final createdDate = createdAt is Timestamp ? createdAt.toDate() : DateTime.now();

    return GestureDetector(
      onTap: () {
        setState(() => _selectedUserId = uid);

        // On narrow screens, show bottom sheet
        if (MediaQuery.of(context).size.width < 900) {
          _showUserDetailSheet(uid, data);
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
                children: [
                  // Avatar
                  CircleAvatar(
                    backgroundColor: isAdmin ? _CoffeePalette.amber : Colors.brown.shade100,
                    radius: 20,
                    child: Text(
                      (email.isNotEmpty ? email[0] : '?').toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isAdmin ? _CoffeePalette.darkBrown : _CoffeePalette.midBrown,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          email,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDisabled ? Colors.grey : _CoffeePalette.darkBrown,
                            decoration: isDisabled ? TextDecoration.lineThrough : null,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (name.isNotEmpty)
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 12,
                              color: _CoffeePalette.lightBrown,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildRoleBadge(isAdmin),
                  const SizedBox(width: 8),
                  _buildStatusBadge(isDisabled),
                  const Spacer(),
                  Text(
                    _formatDate(createdDate),
                    style: TextStyle(fontSize: 11, color: _CoffeePalette.lightBrown),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleBadge(bool isAdmin) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAdmin ? _CoffeePalette.amber.withOpacity(0.3) : _CoffeePalette.lightBrown.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAdmin ? Icons.admin_panel_settings : Icons.person,
            size: 14,
            color: isAdmin ? _CoffeePalette.darkBrown : _CoffeePalette.midBrown,
          ),
          const SizedBox(width: 4),
          Text(
            isAdmin ? 'Admin' : 'Customer',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isAdmin ? _CoffeePalette.darkBrown : _CoffeePalette.midBrown,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(bool isDisabled) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDisabled ? _CoffeePalette.greyBrown.withOpacity(0.2) : _CoffeePalette.darkBrown.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDisabled ? Icons.block : Icons.check_circle,
            size: 14,
            color: isDisabled ? _CoffeePalette.greyBrown : _CoffeePalette.darkBrown,
          ),
          const SizedBox(width: 4),
          Text(
            isDisabled ? 'Disabled' : 'Active',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDisabled ? _CoffeePalette.greyBrown : _CoffeePalette.darkBrown,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserDetailPanel(
    String uid,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
  ) {
    if (users.isEmpty) {
      return _buildEmptyDetailPanel();
    }

    // Find the selected user in the current filtered list.
    // If filters changed and the selected user is no longer present,
    // gracefully fall back to the first available user.
    QueryDocumentSnapshot<Map<String, dynamic>> doc;

    final matching = users.where((d) => d.id == uid);
    if (matching.isNotEmpty) {
      doc = matching.first;
    } else {
      doc = users.first;
    }

    final data = doc.data();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFFFFF8F0),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _buildUserDetailContent(uid, data),
      ),
    );
  }

  Widget _buildUserDetailContent(String uid, Map<String, dynamic> data) {
    final email = data['email'] as String? ?? 'No email';
    final name = data['name'] as String? ?? '-';
    final isAdmin = data['isAdmin'] as bool? ?? false;
    final isDisabled = data['isDisabled'] as bool? ?? false;
    final createdAt = data['createdAt'];
    final createdDate = createdAt is Timestamp ? createdAt.toDate() : DateTime.now();
    final currentAdminUid = FirebaseAuth.instance.currentUser?.uid;
    final isSelf = uid == currentAdminUid;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            CircleAvatar(
              backgroundColor: isAdmin ? _CoffeePalette.amber : Colors.brown.shade100,
              radius: 28,
              child: Text(
                (email.isNotEmpty ? email[0] : '?').toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: isAdmin ? _CoffeePalette.darkBrown : _CoffeePalette.midBrown,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'User Details',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.brown.shade900,
                        ),
                  ),
                  if (isSelf)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'This is you',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Badges
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildRoleBadge(isAdmin),
            _buildStatusBadge(isDisabled),
          ],
        ),
        const SizedBox(height: 24),

        // Info section
        _buildSectionTitle('Account Information'),
        const SizedBox(height: 12),
        _buildInfoRow(Icons.email, 'Email', email),
        _buildInfoRow(Icons.person, 'Name', name),
        _buildInfoRow(Icons.badge, 'User ID', uid, isMono: true),
        _buildInfoRow(Icons.calendar_today, 'Created', _formatDateTime(createdDate)),
        const SizedBox(height: 24),

        // Status controls
        _buildSectionTitle('Account Status'),
        const SizedBox(height: 12),
        _buildStatusControl(uid, isDisabled, isSelf),
        const SizedBox(height: 24),

        // Role controls
        _buildSectionTitle('Admin Role'),
        const SizedBox(height: 12),
        _buildRoleControl(uid, isAdmin, isSelf),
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

  Widget _buildInfoRow(IconData icon, String label, String value, {bool isMono = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.brown.shade400),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: isMono ? 'monospace' : null,
                    fontSize: isMono ? 11 : 14,
                    color: Colors.brown.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusControl(String uid, bool isDisabled, bool isSelf) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.brown.shade100),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDisabled ? 'Account Disabled' : 'Account Active',
                  style: TextStyle(fontWeight: FontWeight.w600, color: _CoffeePalette.darkBrown),
                ),
                const SizedBox(height: 4),
                Text(
                  isDisabled
                      ? 'User cannot log in or place orders'
                      : 'User can access the app normally',
                  style: TextStyle(
                    fontSize: 12,
                    color: _CoffeePalette.lightBrown,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: isSelf ? null : () => _toggleDisabled(uid, isDisabled),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDisabled ? _CoffeePalette.darkBrown : _CoffeePalette.charcoal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(isDisabled ? 'Enable' : 'Disable'),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleControl(String uid, bool isAdmin, bool isSelf) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.brown.shade100),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAdmin ? 'Administrator' : 'Customer',
                  style: TextStyle(fontWeight: FontWeight.w600, color: _CoffeePalette.darkBrown),
                ),
                const SizedBox(height: 4),
                Text(
                  isAdmin
                      ? 'Can manage products, orders, and users'
                      : 'Regular customer account',
                  style: TextStyle(
                    fontSize: 12,
                    color: _CoffeePalette.lightBrown,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _toggleAdmin(uid, isAdmin, isSelf),
            style: ElevatedButton.styleFrom(
              backgroundColor: isAdmin ? _CoffeePalette.midBrown : _CoffeePalette.amber,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(isAdmin ? 'Remove Admin' : 'Make Admin'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleDisabled(String uid, bool currentValue) async {
    final newValue = !currentValue;

    // Confirmation for disabling
    if (newValue) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Disable Account?'),
          content: const Text(
            'This user will no longer be able to log in or place orders. You can re-enable them later.',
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
              child: const Text('Disable'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    try {
      final adminEmail = FirebaseAuth.instance.currentUser?.email ?? 'unknown';

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'isDisabled': newValue,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminEmail,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newValue ? 'User disabled' : 'User enabled'),
          backgroundColor: _CoffeePalette.darkBrown,
        ),
      );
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

  Future<void> _toggleAdmin(String uid, bool currentValue, bool isSelf) async {
    final newValue = !currentValue;

    // If demoting, check if this is the last admin
    if (!newValue) {
      final adminCount = await _countAdmins();
      if (adminCount <= 1) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Cannot remove the last admin. Promote another user first.'),
            backgroundColor: _CoffeePalette.midBrown,
          ),
        );
        return;
      }

      // Self-demotion warning
      if (isSelf) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Remove Your Admin Role?'),
            content: const Text(
              'You will lose access to this admin dashboard. Are you sure?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _CoffeePalette.midBrown,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Yes, Remove'),
              ),
            ],
          ),
        );

        if (confirmed != true) return;
      } else {
        // Confirmation for demoting others
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Remove Admin Role?'),
            content: const Text(
              'This user will no longer be able to access the admin dashboard.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _CoffeePalette.midBrown,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Remove Admin'),
              ),
            ],
          ),
        );

        if (confirmed != true) return;
      }
    } else {
      // Confirmation for promoting
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Make Admin?'),
          content: const Text(
            'This user will be able to manage products, orders, and other users. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _CoffeePalette.amber,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Make Admin'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    try {
      final adminEmail = FirebaseAuth.instance.currentUser?.email ?? 'unknown';

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'isAdmin': newValue,
        'role': newValue ? 'admin' : 'customer',
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminEmail,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newValue ? 'User is now an admin' : 'Admin role removed'),
          backgroundColor: _CoffeePalette.darkBrown,
        ),
      );

      // If self-demoted, sign out
      if (isSelf && !newValue) {
        await FirebaseAuth.instance.signOut();
      }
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

  void _showUserDetailSheet(String uid, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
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
            child: _buildUserDetailContent(uid, data),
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
            Icon(Icons.people, size: 64, color: Colors.brown.shade300),
            const SizedBox(height: 16),
            Text(
              'Select a user',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.brown.shade700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Click on a user to view details and manage',
              style: TextStyle(color: Colors.brown.shade400),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({required bool hasAnyUsers}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasAnyUsers ? Icons.filter_list_off : Icons.people,
            size: 80,
            color: Colors.brown.shade300,
          ),
          const SizedBox(height: 24),
          Text(
            hasAnyUsers ? 'No users match your filters' : 'No users yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.brown.shade900,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            hasAnyUsers
                ? 'Try adjusting your filters to see more users.'
                : 'Users will appear here when they register.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.brown.shade500,
                ),
          ),
          if (hasAnyUsers) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                setState(() {
                  _roleFilter = null;
                  _statusFilter = null;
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
              'Failed to load users',
              style: TextStyle(color: _CoffeePalette.darkBrown),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final d = date.toLocal();
    return '${d.month}/${d.day}/${d.year}';
  }

  String _formatDateTime(DateTime date) {
    final d = date.toLocal();
    return '${d.month}/${d.day}/${d.year} ${d.hour}:${d.minute.toString().padLeft(2, '0')}';
  }
}
