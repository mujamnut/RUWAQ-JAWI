import 'package:flutter/material.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/models/kitab.dart';
import '../../../core/models/category.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/admin_bottom_nav.dart';

class AdminContentScreen extends StatefulWidget {
  const AdminContentScreen({super.key});

  @override
  State<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends State<AdminContentScreen> {
  List<Kitab> _kitabList = [];
  List<Category> _categories = [];
  bool _isLoading = true;
  String? _error;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final categories = await SupabaseService.getActiveCategories();
      final kitabResponse = await SupabaseService.from('kitab')
          .select()
          .order('created_at', ascending: false);
      
      final kitabList = (kitabResponse as List)
          .map((json) => Kitab.fromJson(json))
          .toList();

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
    if (_selectedFilter == 'all') return _kitabList;
    if (_selectedFilter == 'active') return _kitabList.where((k) => k.isActive).toList();
    if (_selectedFilter == 'inactive') return _kitabList.where((k) => !k.isActive).toList();
    if (_selectedFilter == 'premium') return _kitabList.where((k) => k.isPremium).toList();
    if (_selectedFilter == 'free') return _kitabList.where((k) => !k.isPremium).toList();
    
    // Category filter
    return _kitabList.where((k) => k.categoryId == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Urus Kandungan'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNewKitab,
            tooltip: 'Tambah Kitab',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Muat Semula',
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: const AdminBottomNav(currentIndex: 1),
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
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Ralat',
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

    return Column(
      children: [
        _buildFilterBar(),
        _buildStatsBar(),
        Expanded(child: _buildKitabList()),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppTheme.surfaceColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tapis Kandungan',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Semua', 'all'),
                _buildFilterChip('Aktif', 'active'),
                _buildFilterChip('Tidak Aktif', 'inactive'),
                _buildFilterChip('Premium', 'premium'),
                _buildFilterChip('Percuma', 'free'),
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

  Widget _buildStatsBar() {
    final filteredCount = _filteredKitab.length;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.primaryColor.withOpacity(0.05),
      child: Row(
        children: [
          Text(
            '$filteredCount kitab ditemui',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondaryColor,
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: _createNewKitab,
            icon: const Icon(Icons.add),
            label: const Text('Tambah'),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKitabList() {
    final filteredKitab = _filteredKitab;

    if (filteredKitab.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.library_books,
              size: 64,
              color: AppTheme.textSecondaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Tiada kandungan ditemui',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tambah kitab baharu untuk memulakan',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondaryColor,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _createNewKitab,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Kitab'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: AppTheme.textLightColor,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: kitab.isActive ? AppTheme.borderColor : Colors.grey.shade300,
        ),
      ),
      child: InkWell(
        onTap: () => _editKitab(kitab),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kitab.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                            'oleh ${kitab.author}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondaryColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton(
                    icon: Icon(
                      Icons.more_vert,
                      color: AppTheme.textSecondaryColor,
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
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: category.name == 'Tiada Kategori'
                          ? Colors.grey.withOpacity(0.2)
                          : AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      category.name,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: category.name == 'Tiada Kategori'
                            ? Colors.grey
                            : AppTheme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: kitab.isPremium 
                          ? AppTheme.secondaryColor.withOpacity(0.2)
                          : Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      kitab.isPremium ? 'Premium' : 'Percuma',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: kitab.isPremium 
                            ? AppTheme.secondaryColor
                            : Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (!kitab.isActive) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Tidak Aktif',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.play_circle_outline,
                    size: 16,
                    color: kitab.hasVideo 
                        ? AppTheme.primaryColor 
                        : AppTheme.textSecondaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    kitab.hasVideo ? kitab.formattedDuration : 'Tiada video',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.picture_as_pdf,
                    size: 16,
                    color: kitab.hasPdf 
                        ? Colors.red 
                        : AppTheme.textSecondaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    kitab.hasPdf 
                        ? '${kitab.totalPages ?? '?'} halaman'
                        : 'Tiada PDF',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Dikemaskini ${_formatDate(kitab.updatedAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                ],
              ),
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

  void _createNewKitab() {
    Navigator.pushNamed(context, '/admin/content/create');
  }

  void _editKitab(Kitab kitab) {
    Navigator.pushNamed(context, '/admin/content/edit', arguments: kitab);
  }

  void _handleKitabAction(Kitab kitab, String action) async {
    switch (action) {
      case 'edit':
        _editKitab(kitab);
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
        content: Text('Adakah anda pasti untuk memadam "${kitab.title}"?'),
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