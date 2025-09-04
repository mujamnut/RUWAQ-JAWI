import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/dashboard_stat_card.dart';

class AdminDashboardSimple extends StatefulWidget {
  const AdminDashboardSimple({super.key});

  @override
  State<AdminDashboardSimple> createState() => _AdminDashboardSimpleState();
}

class _AdminDashboardSimpleState extends State<AdminDashboardSimple> {
  bool _isLoading = false;
  String? _error;
  
  // Simple stats
  int _totalUsers = 0;
  int _totalKitab = 0;
  int _totalCategories = 0;
  int _activeSubscriptions = 0;

  @override
  void initState() {
    super.initState();
    _loadSimpleStats();
  }

  Future<void> _loadSimpleStats() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load basic stats with individual try-catch
      try {
        final users = await SupabaseService.from('profiles').select('id');
        _totalUsers = users.length;
      } catch (e) {
        debugPrint('Error loading users: $e');
      }

      try {
        final kitab = await SupabaseService.from('kitab').select('id');
        _totalKitab = kitab.length;
      } catch (e) {
        debugPrint('Error loading kitab: $e');
      }

      try {
        final categories = await SupabaseService.from('categories').select('id');
        _totalCategories = categories.length;
      } catch (e) {
        debugPrint('Error loading categories: $e');
      }

      try {
        final subs = await SupabaseService.from('subscriptions')
            .select('id')
            .eq('status', 'active');
        _activeSubscriptions = subs.length;
      } catch (e) {
        debugPrint('Error loading subscriptions: $e');
      }

      setState(() {
        _isLoading = false;
      });

    } catch (e) {
      setState(() {
        _error = 'Error: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Dashboard Admin (Simple)',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSimpleStats,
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
            Text('Memuatkan data...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Dashboard Error',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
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
              onPressed: _loadSimpleStats,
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
      onRefresh: _loadSimpleStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeSection(),
              const SizedBox(height: 24),
              _buildSimpleStatsGrid(),
              const SizedBox(height: 24),
              _buildInfo(),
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
              const Text(
                'Dashboard ringkas (untuk debugging)',
                style: TextStyle(
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSimpleStatsGrid() {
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
          value: _totalUsers.toString(),
          icon: Icons.people,
          color: Colors.blue,
          onTap: () {},
        ),
        DashboardStatCard(
          title: 'Langganan Aktif',
          value: _activeSubscriptions.toString(),
          icon: Icons.card_membership,
          color: Colors.green,
          onTap: () {},
        ),
        DashboardStatCard(
          title: 'Jumlah Kitab',
          value: _totalKitab.toString(),
          icon: Icons.library_books,
          color: AppTheme.primaryColor,
          onTap: () {},
        ),
        DashboardStatCard(
          title: 'Kategori',
          value: _totalCategories.toString(),
          icon: Icons.category,
          color: Colors.orange,
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info, color: Colors.blue.shade600),
              const SizedBox(width: 8),
              Text(
                'Dashboard Ringkas',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Ini adalah versi ringkas dashboard yang menunjukkan statistik asas sahaja. '
            'Jika dashboard utama bermasalah, gunakan yang ini terlebih dahulu.',
          ),
        ],
      ),
    );
  }
}
