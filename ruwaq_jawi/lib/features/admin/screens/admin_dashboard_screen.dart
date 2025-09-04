import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/admin_category_service.dart';
import '../../../core/services/admin_kitab_service.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/dashboard_stat_card.dart';
import 'admin_category_form_screen.dart';
import 'admin_kitab_form_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _recentActivities = [];
  bool _isLoading = true;
  String? _error;

  late AdminCategoryService _categoryService;
  late AdminKitabService _kitabService;

  @override
  void initState() {
    super.initState();
    _categoryService = AdminCategoryService(SupabaseService.client);
    _kitabService = AdminKitabService(SupabaseService.client);
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load dashboard statistics dengan data sebenar
      final futures = await Future.wait([
        _getDashboardStats(),
        _getRecentActivities(),
      ]);

      final stats = futures[0] as Map<String, dynamic>;
      final activities = futures[1] as List<Map<String, dynamic>>;

      setState(() {
        _stats = stats;
        _recentActivities = activities;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Ralat memuatkan data: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<Map<String, dynamic>> _getDashboardStats() async {
    try {
      // Simplified approach with better error handling
      final userStats = await _getUserStatsDirect();
      final paymentStats = await _getPaymentStatsDirect();
      final growthStats = await _getGrowthStatsDirect();
      
      // Service-specific stats with error handling
      Map<String, int> categoryStats = {};
      Map<String, int> kitabStats = {};
      
      try {
        categoryStats = await _categoryService.getCategoryStats();
      } catch (e) {
        debugPrint('Error getting category stats: $e');
        categoryStats = {
          'total_categories': 0,
          'active_categories': 0,
        };
      }
      
      try {
        kitabStats = await _kitabService.getKitabStats();
      } catch (e) {
        debugPrint('Error getting kitab stats: $e');
        kitabStats = {
          'total_kitab': 0,
          'active_kitab': 0,
          'premium_kitab': 0,
          'free_kitab': 0,
          'ebook_available': 0,
          'video_available': 0,
        };
      }

      return {
        // User stats dari RPC
        'totalUsers': userStats['total_users'] ?? 0,
        'activeSubscriptions': userStats['active_subscriptions'] ?? 0,
        'inactiveUsers': userStats['inactive_users'] ?? 0,

        // Content stats dari services
        'totalCategories': categoryStats['total_categories'] ?? 0,
        'activeCategories': categoryStats['active_categories'] ?? 0,
        'totalKitab': kitabStats['total_kitab'] ?? 0,
        'activeKitab': kitabStats['active_kitab'] ?? 0,
        'premiumKitab': kitabStats['premium_kitab'] ?? 0,
        'freeKitab': kitabStats['free_kitab'] ?? 0,
        'ebookAvailable': kitabStats['ebook_available'] ?? 0,
        'videoAvailable': kitabStats['video_available'] ?? 0,

        // Payment stats dari RPC
        'pendingPayments': paymentStats['pending_payments'] ?? 0,
        'totalRevenue': paymentStats['total_revenue'] ?? 0.0,
        'revenueThisMonth': paymentStats['monthly_revenue'] ?? 0.0,
        'successfulPayments': paymentStats['successful_payments'] ?? 0,

        // Growth percentages dari RPC calculation
        'userGrowthPercent': growthStats['user_growth_percent'] ?? 0.0,
        'subscriptionGrowthPercent': growthStats['subscription_growth_percent'] ?? 0.0,
        'revenueGrowthPercent': growthStats['revenue_growth_percent'] ?? 0.0,
        
        // Additional growth data
        'currentMonthUsers': growthStats['current_month_users'] ?? 0,
        'previousMonthUsers': growthStats['previous_month_users'] ?? 0,
        'currentMonthSubscriptions': growthStats['current_month_subscriptions'] ?? 0,
        'previousMonthSubscriptions': growthStats['previous_month_subscriptions'] ?? 0,
        'currentMonthRevenue': growthStats['current_month_revenue'] ?? 0.0,
        'previousMonthRevenue': growthStats['previous_month_revenue'] ?? 0.0,
      };
    } catch (e) {
      debugPrint('Error in _getDashboardStats: $e');
      // Return safe fallback data to prevent app crashes
      return {
        'totalUsers': 0,
        'activeSubscriptions': 0,
        'inactiveUsers': 0,
        'totalCategories': 0,
        'activeCategories': 0,
        'totalKitab': 0,
        'activeKitab': 0,
        'premiumKitab': 0,
        'freeKitab': 0,
        'ebookAvailable': 0,
        'videoAvailable': 0,
        'pendingPayments': 0,
        'totalRevenue': 0.0,
        'revenueThisMonth': 0.0,
        'successfulPayments': 0,
        'userGrowthPercent': 0.0,
        'subscriptionGrowthPercent': 0.0,
        'revenueGrowthPercent': 0.0,
        'currentMonthUsers': 0,
        'previousMonthUsers': 0,
        'currentMonthSubscriptions': 0,
        'previousMonthSubscriptions': 0,
        'currentMonthRevenue': 0.0,
        'previousMonthRevenue': 0.0,
      };
    }
  }

  // Direct database query methods (reliable and fast)
  Future<Map<String, dynamic>> _getUserStatsDirect() async {
    try {
      // Use direct queries instead of RPC for better reliability
      return {
        'total_users': await _getTotalUsers(),
        'active_subscriptions': await _getActiveSubscriptions(),
        'inactive_users': await _getInactiveUsers(),
      };
    } catch (e) {
      debugPrint('Error getting user stats: $e');
      return {
        'total_users': 0,
        'active_subscriptions': 0,
        'inactive_users': 0,
      };
    }
  }
  
  Future<Map<String, dynamic>> _getPaymentStatsDirect() async {
    try {
      // Direct payment calculations (more reliable than RPC)
      return {
        'pending_payments': await _getPendingPayments(),
        'total_revenue': await _calculateTotalRevenue(),
        'monthly_revenue': await _calculateMonthlyRevenue(),
        'successful_payments': await _getSuccessfulPayments(),
      };
    } catch (e) {
      debugPrint('Error getting payment stats: $e');
      return {
        'pending_payments': 0,
        'total_revenue': 0.0,
        'monthly_revenue': 0.0,
        'successful_payments': 0,
      };
    }
  }
  
  Future<Map<String, dynamic>> _getGrowthStatsDirect() async {
    try {
      // Simplified growth calculations with better error handling
      int currentMonthUsers = 0;
      int previousMonthUsers = 0;
      int currentMonthSubs = 0;
      int previousMonthSubs = 0;
      double currentMonthRevenue = 0.0;
      double previousMonthRevenue = 0.0;
      
      try {
        currentMonthUsers = await _getCurrentMonthUsers();
      } catch (e) {
        debugPrint('Error getting current month users: $e');
      }
      
      try {
        previousMonthUsers = await _getPreviousMonthUsers();
      } catch (e) {
        debugPrint('Error getting previous month users: $e');
      }
      
      try {
        currentMonthSubs = await _getCurrentMonthSubscriptions();
      } catch (e) {
        debugPrint('Error getting current month subscriptions: $e');
      }
      
      try {
        previousMonthSubs = await _getPreviousMonthSubscriptions();
      } catch (e) {
        debugPrint('Error getting previous month subscriptions: $e');
      }
      
      try {
        currentMonthRevenue = await _getCurrentMonthRevenue();
      } catch (e) {
        debugPrint('Error getting current month revenue: $e');
      }
      
      try {
        previousMonthRevenue = await _getPreviousMonthRevenue();
      } catch (e) {
        debugPrint('Error getting previous month revenue: $e');
      }
      
      // Calculate growth percentages safely
      double userGrowthPercent = 0.0;
      if (previousMonthUsers > 0) {
        userGrowthPercent = ((currentMonthUsers - previousMonthUsers) / previousMonthUsers * 100);
      } else if (currentMonthUsers > 0) {
        userGrowthPercent = 100.0;
      }
      
      double subscriptionGrowthPercent = 0.0;
      if (previousMonthSubs > 0) {
        subscriptionGrowthPercent = ((currentMonthSubs - previousMonthSubs) / previousMonthSubs * 100);
      } else if (currentMonthSubs > 0) {
        subscriptionGrowthPercent = 100.0;
      }
      
      double revenueGrowthPercent = 0.0;
      if (previousMonthRevenue > 0) {
        revenueGrowthPercent = ((currentMonthRevenue - previousMonthRevenue) / previousMonthRevenue * 100);
      } else if (currentMonthRevenue > 0) {
        revenueGrowthPercent = 100.0;
      }
      
      return {
        'user_growth_percent': userGrowthPercent,
        'subscription_growth_percent': subscriptionGrowthPercent,
        'revenue_growth_percent': revenueGrowthPercent,
        'current_month_users': currentMonthUsers,
        'previous_month_users': previousMonthUsers,
        'current_month_subscriptions': currentMonthSubs,
        'previous_month_subscriptions': previousMonthSubs,
        'current_month_revenue': currentMonthRevenue,
        'previous_month_revenue': previousMonthRevenue,
      };
    } catch (e) {
      debugPrint('Error getting growth stats: $e');
      // Return reasonable fallback data
      return {
        'user_growth_percent': 0.0,
        'subscription_growth_percent': 0.0,
        'revenue_growth_percent': 0.0,
        'current_month_users': 0,
        'previous_month_users': 0,
        'current_month_subscriptions': 0,
        'previous_month_subscriptions': 0,
        'current_month_revenue': 0.0,
        'previous_month_revenue': 0.0,
      };
    }
  }

  // Fallback methods untuk individual queries (kept for compatibility)
  Future<int> _getTotalUsers() async {
    try {
      final data = await SupabaseService.from('profiles')
          .select('id');
      return data.length;
    } catch (e) {
      debugPrint('Error getting total users: $e');
      return 0;
    }
  }
  
  Future<int> _getActiveSubscriptions() async {
    try {
      final data = await SupabaseService.from('subscriptions')
          .select('id')
          .eq('status', 'active')
          .gt('current_period_end', DateTime.now().toIso8601String());
      return data.length;
    } catch (e) {
      debugPrint('Error getting active subscriptions: $e');
      return 0;
    }
  }
  
  Future<int> _getPendingPayments() async {
    try {
      final data = await SupabaseService.from('payments')
          .select('id')
          .eq('status', 'pending');
      return data.length;
    } catch (e) {
      debugPrint('Error getting pending payments: $e');
      return 0;
    }
  }

  Future<double> _calculateTotalRevenue() async {
    try {
      // Direct calculation (more reliable than RPC)
      final payments = await SupabaseService.from('payments')
          .select('amount_cents')
          .eq('status', 'succeeded');

      double total = 0;
      for (final payment in payments) {
        total += (payment['amount_cents'] as int? ?? 0) / 100;
      }
      return total;
    } catch (e) {
      debugPrint('Error calculating total revenue: $e');
      return 0.0;
    }
  }

  Future<double> _calculateMonthlyRevenue() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);

      final payments = await SupabaseService.from('payments')
          .select('amount_cents')
          .eq('status', 'succeeded')
          .gte('paid_at', startOfMonth.toIso8601String());

      double total = 0;
      for (final payment in payments) {
        total += (payment['amount_cents'] as int? ?? 0) / 100;
      }
      return total;
    } catch (e) {
      return 0.0;
    }
  }

  // Additional helper methods for growth calculations
  Future<int> _getInactiveUsers() async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final data = await SupabaseService.from('profiles')
          .select('id')
          .lt('created_at', thirtyDaysAgo.toIso8601String());
      return data.length;
    } catch (e) {
      return 0;
    }
  }

  Future<int> _getSuccessfulPayments() async {
    try {
      final data = await SupabaseService.from('payments')
          .select('id')
          .eq('status', 'succeeded');
      return data.length;
    } catch (e) {
      return 0;
    }
  }

  Future<int> _getCurrentMonthUsers() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final data = await SupabaseService.from('profiles')
          .select('id')
          .gte('created_at', startOfMonth.toIso8601String());
      return data.length;
    } catch (e) {
      return 0;
    }
  }

  Future<int> _getPreviousMonthUsers() async {
    try {
      final now = DateTime.now();
      final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
      final endOfLastMonth = DateTime(now.year, now.month, 1);
      final data = await SupabaseService.from('profiles')
          .select('id')
          .gte('created_at', startOfLastMonth.toIso8601String())
          .lt('created_at', endOfLastMonth.toIso8601String());
      return data.length;
    } catch (e) {
      return 0;
    }
  }

  Future<int> _getCurrentMonthSubscriptions() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final data = await SupabaseService.from('subscriptions')
          .select('id')
          .eq('status', 'active')
          .gte('created_at', startOfMonth.toIso8601String());
      return data.length;
    } catch (e) {
      return 0;
    }
  }

  Future<int> _getPreviousMonthSubscriptions() async {
    try {
      final now = DateTime.now();
      final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
      final endOfLastMonth = DateTime(now.year, now.month, 1);
      final data = await SupabaseService.from('subscriptions')
          .select('id')
          .eq('status', 'active')
          .gte('created_at', startOfLastMonth.toIso8601String())
          .lt('created_at', endOfLastMonth.toIso8601String());
      return data.length;
    } catch (e) {
      return 0;
    }
  }

  Future<double> _getCurrentMonthRevenue() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final payments = await SupabaseService.from('payments')
          .select('amount_cents')
          .eq('status', 'succeeded')
          .gte('paid_at', startOfMonth.toIso8601String());
      
      double total = 0;
      for (final payment in payments) {
        total += (payment['amount_cents'] as int? ?? 0) / 100;
      }
      return total;
    } catch (e) {
      return 0.0;
    }
  }

  Future<double> _getPreviousMonthRevenue() async {
    try {
      final now = DateTime.now();
      final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
      final endOfLastMonth = DateTime(now.year, now.month, 1);
      final payments = await SupabaseService.from('payments')
          .select('amount_cents')
          .eq('status', 'succeeded')
          .gte('paid_at', startOfLastMonth.toIso8601String())
          .lt('paid_at', endOfLastMonth.toIso8601String());
      
      double total = 0;
      for (final payment in payments) {
        total += (payment['amount_cents'] as int? ?? 0) / 100;
      }
      return total;
    } catch (e) {
      return 0.0;
    }
  }

  Future<List<Map<String, dynamic>>> _getRecentActivities() async {
    try {
      // Get recent activities dari berbagai table
      final activities = <Map<String, dynamic>>[];

      // Recent new users
      final recentUsers = await SupabaseService.from('profiles')
          .select('full_name, created_at')
          .order('created_at', ascending: false)
          .limit(5);

      for (final user in recentUsers) {
        activities.add({
          'type': 'new_user',
          'icon': Icons.person_add,
          'color': Colors.green,
          'title': 'Pengguna baru mendaftar',
          'subtitle': user['full_name'] ?? 'Pengguna baharu',
          'time': _formatActivityTime(DateTime.parse(user['created_at'])),
        });
      }

      // Recent kitab added
      final recentKitab = await SupabaseService.from('kitab')
          .select('title, created_at')
          .order('created_at', ascending: false)
          .limit(3);

      for (final kitab in recentKitab) {
        activities.add({
          'type': 'new_kitab',
          'icon': Icons.library_books,
          'color': AppTheme.primaryColor,
          'title': 'Kitab baharu ditambah',
          'subtitle': kitab['title'],
          'time': _formatActivityTime(DateTime.parse(kitab['created_at'])),
        });
      }

      // Recent subscriptions
      final recentSubscriptions = await SupabaseService.from('subscriptions')
          .select('amount, created_at')
          .eq('status', 'active')
          .order('created_at', ascending: false)
          .limit(3);

      for (final sub in recentSubscriptions) {
        activities.add({
          'type': 'new_subscription',
          'icon': Icons.card_membership,
          'color': Colors.orange,
          'title': 'Langganan baharu',
          'subtitle': 'RM ${sub['amount']}',
          'time': _formatActivityTime(DateTime.parse(sub['created_at'])),
        });
      }

      // Sort by time dan return
      activities.sort((a, b) => b['time'].compareTo(a['time']));
      return activities.take(10).toList();
    } catch (e) {
      return [];
    }
  }

  String _formatActivityTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Baru saja';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minit lalu';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    } else {
      return '${difference.inDays} hari lalu';
    }
  }

  // Navigation methods
  Future<void> _navigateToCategoryForm() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AdminCategoryFormScreen()),
    );

    if (result == true) {
      // Refresh dashboard jika category berjaya ditambah
      _loadDashboardData();
    }
  }

  Future<void> _navigateToKitabForm() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminKitabFormScreen(),
      ),
    );
    
    if (result != null) {
      // Refresh dashboard jika kitab berjaya ditambah
      _loadDashboardData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Dashboard Admin',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboardData,
            tooltip: 'Muat Semula',
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 0),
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
            Text('Memuatkan data dashboard...'),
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
              'Ralat Dashboard',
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
              onPressed: _loadDashboardData,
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

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      color: AppTheme.primaryColor,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeSection(),
              const SizedBox(height: 24),
              _buildStatsGrid(),
              const SizedBox(height: 24),
              _buildQuickActions(),
              const SizedBox(height: 24),
              _buildRecentActivity(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryColor,
                AppTheme.primaryColor.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Assalamualaikum',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textLightColor,
                ),
              ),
              Text(
                authProvider.userProfile?.fullName ?? 'Admin',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.textLightColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Panel kawalan sistem Maktabah',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textLightColor.withOpacity(0.9),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        DashboardStatCard(
          title: 'Jumlah Pengguna',
          value: _stats['totalUsers']?.toString() ?? '0',
          icon: Icons.people,
          color: Colors.blue,
          onTap: () => Navigator.pushNamed(context, '/admin/users'),
        ),
        DashboardStatCard(
          title: 'Langganan Aktif',
          value: _stats['activeSubscriptions']?.toString() ?? '0',
          icon: Icons.card_membership,
          color: Colors.green,
          onTap: () => Navigator.pushNamed(context, '/admin/subscriptions'),
        ),
        DashboardStatCard(
          title: 'Jumlah Kitab',
          value: _stats['totalKitab']?.toString() ?? '0',
          icon: Icons.library_books,
          color: AppTheme.primaryColor,
          onTap: () => Navigator.pushNamed(context, '/admin/content'),
        ),
        DashboardStatCard(
          title: 'Transaksi Pending',
          value: _stats['pendingTransactions']?.toString() ?? '0',
          icon: Icons.pending_actions,
          color: Colors.orange,
          onTap: () => Navigator.pushNamed(context, '/admin/transactions'),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tindakan Pantas',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Tambah Kitab',
                Icons.add_circle,
                AppTheme.primaryColor,
                () => _navigateToKitabForm(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Tambah Kategori',
                Icons.category,
                Colors.purple,
                () => _navigateToCategoryForm(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Analisis',
                Icons.analytics,
                Colors.blue,
                () => Navigator.pushNamed(context, '/admin/analytics'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Tetapan',
                Icons.settings,
                Colors.orange,
                () => Navigator.pushNamed(context, '/admin/settings'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aktiviti Terkini',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Column(
            children: [
              // Display real recent activities
              if (_recentActivities.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tiada aktiviti terkini',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              else
                ..._recentActivities
                    .take(5)
                    .map(
                      (activity) => _buildActivityItem(
                        activity['title'] as String,
                        activity['subtitle'] as String,
                        activity['time'] as String,
                        activity['icon'] as IconData,
                        activity['color'] as Color,
                      ),
                    ),

              // View all button
              ListTile(
                title: Text(
                  'Lihat Semua Aktiviti',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  color: AppTheme.primaryColor,
                  size: 16,
                ),
                onTap: () => Navigator.pushNamed(context, '/admin/logs'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityItem(
    String title,
    String subtitle,
    String time,
    IconData icon,
    Color color,
  ) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.1),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          Text(
            time,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondaryColor),
          ),
        ],
      ),
    );
  }
}
