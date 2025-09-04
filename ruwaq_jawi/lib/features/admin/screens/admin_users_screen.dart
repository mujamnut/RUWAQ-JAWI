import 'package:flutter/material.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/models/subscription.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/admin_bottom_nav.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<UserProfile> _users = [];
  Map<String, Subscription?> _userSubscriptions = {};
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load all user profiles
      final usersResponse = await SupabaseService.from(
        'profiles',
      ).select().order('created_at', ascending: false);

      final users = (usersResponse as List)
          .map((json) => UserProfile.fromJson(json))
          .toList();

      // Load active subscriptions for each user
      final subscriptionsResponse = await SupabaseService.from('subscriptions')
          .select()
          .eq('status', 'active')
          .gt('current_period_end', DateTime.now().toIso8601String());

      final subscriptions = (subscriptionsResponse as List)
          .map((json) => Subscription.fromJson(json))
          .toList();

      // Map subscriptions to users
      final userSubscriptionMap = <String, Subscription?>{};
      for (final user in users) {
        userSubscriptionMap[user.id] = subscriptions
            .where((sub) => sub.userId == user.id)
            .firstOrNull;
      }

      setState(() {
        _users = users;
        _userSubscriptions = userSubscriptionMap;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Ralat memuatkan pengguna: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  List<UserProfile> get _filteredUsers {
    var filtered = _users;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((user) {
        final query = _searchQuery.toLowerCase();
        return (user.fullName?.toLowerCase().contains(query) ?? false) ||
            user.id.toLowerCase().contains(query);
      }).toList();
    }

    // Apply status filter
    switch (_selectedFilter) {
      case 'active':
        filtered = filtered
            .where((user) => _userSubscriptions[user.id] != null)
            .toList();
        break;
      case 'inactive':
        filtered = filtered
            .where((user) => _userSubscriptions[user.id] == null)
            .toList();
        break;
      case 'admin':
        filtered = filtered.where((user) => user.isAdmin).toList();
        break;
      case 'student':
        filtered = filtered.where((user) => user.isStudent).toList();
        break;
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Urus Pengguna'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
            tooltip: 'Muat Semula',
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 2),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Memuatkan pengguna...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Ralat',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondaryColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadUsers,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: AppTheme.textLightColor,
              ),
              child: const Text('Cuba Lagi'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        _buildSearchAndFilters(),
        _buildStatsBar(),
        Expanded(child: _buildUsersList()),
      ],
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppTheme.surfaceColor,
      child: Column(
        children: [
          // Search Bar
          TextField(
            decoration: InputDecoration(
              hintText: 'Cari pengguna...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: AppTheme.backgroundColor,
            ),
            onChanged: (value) {
              setState(() => _searchQuery = value);
            },
          ),
          const SizedBox(height: 12),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Semua', 'all'),
                _buildFilterChip('Langganan Aktif', 'active'),
                _buildFilterChip('Tiada Langganan', 'inactive'),
                _buildFilterChip('Admin', 'admin'),
                _buildFilterChip('Pelajar', 'student'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;

    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = selected ? value : 'all';
          });
        },
        selectedColor: AppTheme.primaryColor.withOpacity(0.2),
        backgroundColor: AppTheme.backgroundColor,
        checkmarkColor: AppTheme.primaryColor,
        labelStyle: TextStyle(
          color: isSelected
              ? AppTheme.primaryColor
              : AppTheme.textSecondaryColor,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildStatsBar() {
    final filteredCount = _filteredUsers.length;
    final activeSubsCount = _filteredUsers
        .where((user) => _userSubscriptions[user.id] != null)
        .length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppTheme.primaryColor.withOpacity(0.05),
      child: Row(
        children: [
          Text(
            '$filteredCount pengguna',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 16),
          Container(width: 1, height: 16, color: AppTheme.borderColor),
          const SizedBox(width: 16),
          Text(
            '$activeSubsCount aktif',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.green,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersList() {
    final filteredUsers = _filteredUsers;

    if (filteredUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: AppTheme.textSecondaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Tiada pengguna ditemui'
                  : 'Belum ada pengguna',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Cuba cari dengan nama lain'
                  : 'Pengguna akan muncul di sini setelah mendaftar',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUsers,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filteredUsers.length,
        itemBuilder: (context, index) {
          return _buildUserCard(filteredUsers[index]);
        },
      ),
    );
  }

  Widget _buildUserCard(UserProfile user) {
    final subscription = _userSubscriptions[user.id];
    final hasActiveSubscription = subscription != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: InkWell(
        onTap: () => _showUserDetails(user),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: user.isAdmin
                        ? Colors.purple.withOpacity(0.1)
                        : AppTheme.primaryColor.withOpacity(0.1),
                    child: Icon(
                      user.isAdmin ? Icons.admin_panel_settings : Icons.person,
                      color: user.isAdmin
                          ? Colors.purple
                          : AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName ?? 'Tiada Nama',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user.id,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppTheme.textSecondaryColor,
                                fontFamily: 'monospace',
                              ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton(
                    icon: Icon(
                      Icons.more_vert,
                      color: AppTheme.textSecondaryColor,
                    ),
                    onSelected: (value) => _handleUserAction(user, value),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: Row(
                          children: [
                            Icon(Icons.visibility),
                            SizedBox(width: 8),
                            Text('Lihat Detail'),
                          ],
                        ),
                      ),
                      if (!user.isAdmin) ...[
                        PopupMenuItem(
                          value: hasActiveSubscription
                              ? 'deactivate'
                              : 'activate',
                          child: Row(
                            children: [
                              Icon(
                                hasActiveSubscription
                                    ? Icons.cancel
                                    : Icons.check_circle,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                hasActiveSubscription
                                    ? 'Batalkan Langganan'
                                    : 'Aktifkan Langganan',
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'promote',
                          child: Row(
                            children: [
                              Icon(Icons.admin_panel_settings),
                              SizedBox(width: 8),
                              Text('Jadikan Admin'),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: user.isAdmin
                          ? Colors.purple.withOpacity(0.2)
                          : Colors.blue.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      user.role.toUpperCase(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: user.isAdmin ? Colors.purple : Colors.blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: hasActiveSubscription
                          ? Colors.green.withOpacity(0.2)
                          : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      hasActiveSubscription ? 'AKTIF' : 'TIADA LANGGANAN',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: hasActiveSubscription
                            ? Colors.green
                            : Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDate(user.createdAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                ],
              ),
              if (hasActiveSubscription) ...[
                const SizedBox(height: 8),
                Text(
                  'Langganan: ${subscription.planDisplayName} (${subscription.daysRemaining} hari lagi)',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} hari lalu';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} jam lalu';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minit lalu';
    } else {
      return 'Baru sahaja';
    }
  }

  void _showUserDetails(UserProfile user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildUserDetailSheet(user),
    );
  }

  Widget _buildUserDetailSheet(UserProfile user) {
    final subscription = _userSubscriptions[user.id];

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: user.isAdmin
                      ? Colors.purple.withOpacity(0.1)
                      : AppTheme.primaryColor.withOpacity(0.1),
                  child: Icon(
                    user.isAdmin ? Icons.admin_panel_settings : Icons.person,
                    size: 40,
                    color: user.isAdmin ? Colors.purple : AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.fullName ?? 'Tiada Nama',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  user.role.toUpperCase(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ],
            ),
          ),

          // User Details
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailRow('ID Pengguna', user.id),
                  _buildDetailRow('Telefon', user.phoneNumber ?? 'Tiada'),
                  _buildDetailRow(
                    'Tarikh Daftar',
                    _formatFullDate(user.createdAt),
                  ),
                  _buildDetailRow(
                    'Kemaskini Terakhir',
                    _formatFullDate(user.updatedAt),
                  ),

                  if (subscription != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Maklumat Langganan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDetailRow('Pelan', subscription.planDisplayName),
                    _buildDetailRow(
                      'Status',
                      subscription.status.toUpperCase(),
                    ),
                    _buildDetailRow(
                      'Tarikh Mula',
                      _formatFullDate(subscription.startDate),
                    ),
                    _buildDetailRow(
                      'Tarikh Tamat',
                      _formatFullDate(subscription.endDate),
                    ),
                    _buildDetailRow(
                      'Hari Berbaki',
                      '${subscription.daysRemaining} hari',
                    ),
                    _buildDetailRow('Jumlah', subscription.formattedAmount),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatFullDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _handleUserAction(UserProfile user, String action) async {
    switch (action) {
      case 'view':
        _showUserDetails(user);
        break;
      case 'activate':
        await _activateSubscription(user);
        break;
      case 'deactivate':
        await _deactivateSubscription(user);
        break;
      case 'promote':
        await _promoteToAdmin(user);
        break;
    }
  }

  Future<void> _activateSubscription(UserProfile user) async {
    // Show dialog to select plan and duration
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aktifkan Langganan'),
        content: const Text('Fungsi ini akan tersedia tidak lama lagi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _deactivateSubscription(UserProfile user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Langganan'),
        content: Text('Batalkan langganan untuk ${user.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Implement subscription cancellation logic
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fungsi ini akan tersedia tidak lama lagi.'),
        ),
      );
    }
  }

  Future<void> _promoteToAdmin(UserProfile user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Jadikan Admin'),
        content: Text('Jadikan ${user.fullName} sebagai admin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Jadikan Admin'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await SupabaseService.from(
          'profiles',
        ).update({'role': 'admin'}).eq('id', user.id);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.fullName} telah dijadikan admin'),
            backgroundColor: Colors.green,
          ),
        );

        _loadUsers();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ralat: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
