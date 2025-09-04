import 'package:flutter/material.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/models/kitab.dart';
import '../../../core/models/category.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/admin_bottom_nav.dart';
import '../widgets/quick_kitab_form.dart';

class AdminContentEnhanced extends StatefulWidget {
  const AdminContentEnhanced({super.key});

  @override
  State<AdminContentEnhanced> createState() => _AdminContentEnhancedState();
}

class _AdminContentEnhancedState extends State<AdminContentEnhanced>
    with TickerProviderStateMixin {
  List<Kitab> _kitabList = [];
  List<Category> _categories = [];
  bool _isLoading = true;
  String? _error;
  String _selectedFilter = 'all';
  String _searchQuery = '';
  
  // Tab controller for organizing content
  late TabController _tabController;
  
  // Controllers
  final _searchController = TextEditingController();

  // Stats
  int _totalKitab = 0;
  int _activeKitab = 0;
  int _premiumKitab = 0;
  int _freeKitab = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load categories and kitab data
      final categories = await SupabaseService.getActiveCategories();
      final kitabResponse = await SupabaseService.from('kitab')
          .select('''
            *,
            categories:category_id(name)
          ''')
          .order('updated_at', ascending: false);
      
      final kitabList = (kitabResponse as List)
          .map((json) => Kitab.fromJson(json))
          .toList();

      // Calculate stats
      _totalKitab = kitabList.length;
      _activeKitab = kitabList.where((k) => k.isActive).length;
      _premiumKitab = kitabList.where((k) => k.isPremium).length;
      _freeKitab = kitabList.where((k) => !k.isPremium).length;

      setState(() {
        _categories = categories;
        _kitabList = kitabList;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Ralat memuatkan data: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  List<Kitab> get _filteredKitab {
    List<Kitab> filtered = List.from(_kitabList);

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((k) {
        return k.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               (k.author?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
               (k.description?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
      }).toList();
    }

    // Apply tab filter
    switch (_tabController.index) {
      case 0: // All
        break;
      case 1: // Active only
        filtered = filtered.where((k) => k.isActive).toList();
        break;
      case 2: // Premium only
        filtered = filtered.where((k) => k.isPremium).toList();
        break;
      case 3: // Free only
        filtered = filtered.where((k) => !k.isPremium).toList();
        break;
    }

    // Apply additional filter
    if (_selectedFilter != 'all') {
      if (_selectedFilter == 'active') {
        filtered = filtered.where((k) => k.isActive).toList();
      } else if (_selectedFilter == 'inactive') {
        filtered = filtered.where((k) => !k.isActive).toList();
      } else if (_selectedFilter == 'premium') {
        filtered = filtered.where((k) => k.isPremium).toList();
      } else if (_selectedFilter == 'free') {
        filtered = filtered.where((k) => !k.isPremium).toList();
      } else if (_selectedFilter == 'complete') {
        filtered = filtered.where((k) => k.isComplete).toList();
      } else if (_selectedFilter == 'incomplete') {
        filtered = filtered.where((k) => !k.isComplete).toList();
      } else {
        // Category filter
        filtered = filtered.where((k) => k.categoryId == _selectedFilter).toList();
      }
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Pengurusan Kandungan'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNewKitab,
            tooltip: 'Tambah Kitab Baru',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Muat Semula',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.download),
                    SizedBox(width: 8),
                    Text('Export Data'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'bulk_actions',
                child: Row(
                  children: [
                    Icon(Icons.check_box),
                    SizedBox(width: 8),
                    Text('Bulk Actions'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings),
                    SizedBox(width: 8),
                    Text('Tetapan'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          onTap: (_) => setState(() {}),
          labelColor: AppTheme.textLightColor,
          unselectedLabelColor: AppTheme.textLightColor.withOpacity(0.7),
          indicatorColor: AppTheme.textLightColor,
          tabs: [
            Tab(text: 'Semua ($_totalKitab)'),
            Tab(text: 'Aktif ($_activeKitab)'),
            Tab(text: 'Premium ($_premiumKitab)'),
            Tab(text: 'Percuma ($_freeKitab)'),
          ],
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 1),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNewKitab,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add),
      ),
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
            Text('Memuatkan kandungan...'),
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
              'Ralat Memuat Kandungan',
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
              onPressed: _loadData,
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

    return TabBarView(
      controller: _tabController,
      children: [
        _buildContentList(), // All
        _buildContentList(), // Active
        _buildContentList(), // Premium  
        _buildContentList(), // Free
      ],
    );
  }

  Widget _buildContentList() {
    return Column(
      children: [
        _buildSearchAndFilter(),
        _buildStatsRow(),
        Expanded(child: _buildKitabGrid()),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppTheme.surfaceColor,
      child: Column(
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Cari kitab, pengarang, atau penerangan...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: AppTheme.backgroundColor,
            ),
          ),
          const SizedBox(height: 12),
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Semua', 'all'),
                _buildFilterChip('Lengkap', 'complete'),
                _buildFilterChip('Tidak Lengkap', 'incomplete'),
                const VerticalDivider(),
                ..._categories.map((category) => 
                  _buildFilterChip(category.name, category.id)),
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
          color: isSelected ? AppTheme.primaryColor : AppTheme.textSecondaryColor,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    final filteredCount = _filteredKitab.length;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.primaryColor.withOpacity(0.05),
      child: Row(
        children: [
          Icon(Icons.library_books, 
            color: AppTheme.primaryColor, 
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            '$filteredCount kandungan ditemui',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          // Quick stats
          _buildQuickStat(
            'Video: ${_filteredKitab.where((k) => k.hasVideo).length}',
            Icons.play_circle_outline,
            Colors.red,
          ),
          const SizedBox(width: 12),
          _buildQuickStat(
            'PDF: ${_filteredKitab.where((k) => k.hasPdf).length}',
            Icons.picture_as_pdf,
            Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStat(String label, IconData icon, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildKitabGrid() {
    final filteredKitab = _filteredKitab;

    if (filteredKitab.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _searchQuery.isNotEmpty ? Icons.search_off : Icons.library_books,
              size: 64,
              color: AppTheme.textSecondaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty 
                  ? 'Tiada kandungan sepadan dengan carian'
                  : 'Tiada kandungan ditemui',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty 
                  ? 'Cuba kata kunci lain atau kosongkan carian'
                  : 'Tambah kitab baharu untuk memulakan',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondaryColor,
              ),
            ),
            const SizedBox(height: 24),
            if (_searchQuery.isEmpty) ...[
              ElevatedButton.icon(
                onPressed: _createNewKitab,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Kitab Pertama'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: AppTheme.textLightColor,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.primaryColor,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.75,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: filteredKitab.length,
        itemBuilder: (context, index) {
          return _buildKitabCard(filteredKitab[index]);
        },
      ),
    );
  }

  Widget _buildKitabCard(Kitab kitab) {
    final category = _categories.firstWhere(
      (c) => c.id == kitab.categoryId,
      orElse: () => Category(
        id: '',
        name: 'Tiada Kategori',
        sortOrder: 0,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _editKitab(kitab),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with thumbnail/placeholder
            Container(
              height: 100,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Stack(
                children: [
                  // Thumbnail or placeholder
                  Center(
                    child: kitab.thumbnailUrl != null
                        ? ClipRRect(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(12),
                              topRight: Radius.circular(12),
                            ),
                            child: Image.network(
                              kitab.thumbnailUrl!,
                              width: double.infinity,
                              height: 100,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildPlaceholderThumbnail(kitab);
                              },
                            ),
                          )
                        : _buildPlaceholderThumbnail(kitab),
                  ),
                  // Status indicators
                  Positioned(
                    top: 8,
                    right: 8,
                    child: PopupMenuButton(
                      icon: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.more_vert,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      onSelected: (value) => _handleKitabAction(kitab, value),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'duplicate',
                          child: Row(
                            children: [
                              Icon(Icons.copy),
                              SizedBox(width: 8),
                              Text('Duplikasi'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: kitab.isActive ? 'deactivate' : 'activate',
                          child: Row(
                            children: [
                              Icon(kitab.isActive ? Icons.visibility_off : Icons.visibility),
                              const SizedBox(width: 8),
                              Text(kitab.isActive ? 'Nyahaktif' : 'Aktifkan'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Padam', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Active status indicator
                  if (!kitab.isActive)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Tidak Aktif',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Content info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      kitab.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: kitab.isActive 
                            ? AppTheme.textPrimaryColor 
                            : AppTheme.textSecondaryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (kitab.author != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        kitab.author!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondaryColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const Spacer(),
                    // Category and premium indicators
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              category.name,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          kitab.isPremium ? Icons.star : Icons.star_border,
                          color: kitab.isPremium ? Colors.amber : Colors.grey,
                          size: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Media indicators
                    Row(
                      children: [
                        if (kitab.hasVideo)
                          const Icon(
                            Icons.play_circle_filled,
                            color: Colors.red,
                            size: 16,
                          ),
                        if (kitab.hasVideo && kitab.hasPdf)
                          const SizedBox(width: 4),
                        if (kitab.hasPdf)
                          const Icon(
                            Icons.picture_as_pdf,
                            color: Colors.blue,
                            size: 16,
                          ),
                        const Spacer(),
                        Icon(
                          kitab.isComplete ? Icons.check_circle : Icons.error_outline,
                          color: kitab.isComplete ? Colors.green : Colors.orange,
                          size: 16,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderThumbnail(Kitab kitab) {
    return Container(
      width: double.infinity,
      height: 100,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor.withOpacity(0.3),
            AppTheme.primaryColor.withOpacity(0.1),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.library_books,
            color: AppTheme.primaryColor,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            kitab.title.length > 15 
                ? '${kitab.title.substring(0, 15)}...'
                : kitab.title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'export':
        _exportData();
        break;
      case 'bulk_actions':
        _showBulkActions();
        break;
      case 'settings':
        _showSettings();
        break;
    }
  }

  void _exportData() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fungsi export akan dibangunkan'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _showBulkActions() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fungsi bulk actions akan dibangunkan'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _showSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fungsi settings akan dibangunkan'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _createNewKitab() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => QuickKitabForm(
        onSaved: () {
          _loadData();
        },
      ),
    );
  }

  void _editKitab(Kitab kitab) {
    Navigator.pushNamed(context, '/admin/content/edit', arguments: kitab).then((result) {
      if (result == true) {
        _loadData();
      }
    });
  }

  void _handleKitabAction(Kitab kitab, String action) async {
    switch (action) {
      case 'edit':
        _editKitab(kitab);
        break;
      case 'duplicate':
        await _duplicateKitab(kitab);
        break;
      case 'activate':
      case 'deactivate':
        await _toggleKitabStatus(kitab);
        break;
      case 'delete':
        await _deleteKitab(kitab);
        break;
    }
  }

  Future<void> _duplicateKitab(Kitab kitab) async {
    try {
      final duplicateData = kitab.toJson();
      duplicateData.remove('id');
      duplicateData['title'] = '${kitab.title} (Salinan)';
      duplicateData['created_at'] = DateTime.now().toIso8601String();
      duplicateData['updated_at'] = DateTime.now().toIso8601String();
      duplicateData['is_active'] = false; // Make inactive by default

      await SupabaseService.from('kitab').insert(duplicateData);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kitab berjaya diduplikasi'),
          backgroundColor: Colors.green,
        ),
      );

      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ralat menduplikasi: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleKitabStatus(Kitab kitab) async {
    try {
      await SupabaseService.from('kitab')
          .update({'is_active': !kitab.isActive})
          .eq('id', kitab.id);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kitab ${kitab.isActive ? 'dinyahaktifkan' : 'diaktifkan'}',
          ),
          backgroundColor: Colors.green,
        ),
      );

      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ralat: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteKitab(Kitab kitab) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam Kitab'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Adakah anda pasti untuk memadam "${kitab.title}"?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tindakan ini tidak dapat dibatalkan',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Padam'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await SupabaseService.from('kitab').delete().eq('id', kitab.id);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kitab berjaya dipadam'),
            backgroundColor: Colors.green,
          ),
        );

        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ralat memadam kitab: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
