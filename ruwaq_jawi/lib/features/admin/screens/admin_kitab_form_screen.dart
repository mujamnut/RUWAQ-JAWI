import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/services/admin_category_service.dart';
import '../../../core/services/admin_kitab_service.dart';
import '../../../core/services/admin_video_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';

class AdminKitabFormScreen extends StatefulWidget {
  final String? kitabId; // null untuk tambah baru
  final Map<String, dynamic>? kitabData; // data untuk edit

  const AdminKitabFormScreen({
    super.key,
    this.kitabId,
    this.kitabData,
  });

  @override
  State<AdminKitabFormScreen> createState() => _AdminKitabFormScreenState();
}

class _AdminKitabFormScreenState extends State<AdminKitabFormScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _totalPagesController = TextEditingController();
  final _sortOrderController = TextEditingController();
  
  late AdminCategoryService _categoryService;
  late AdminKitabService _kitabService;
  late AdminVideoService _videoService;
  late TabController _tabController;
  
  bool _isPremium = true;
  bool _isActive = true;
  bool _isEbookAvailable = false;
  bool _isLoading = false;
  String? _selectedCategoryId;
  String? _thumbnailUrl;
  String? _pdfUrl;
  File? _selectedThumbnail;
  File? _selectedPdf;
  
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _episodes = [];
  
  bool get _isEditing => widget.kitabId != null;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _categoryService = AdminCategoryService(SupabaseService.client);
    _kitabService = AdminKitabService(SupabaseService.client);
    _videoService = AdminVideoService(SupabaseService.client);
    
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadCategories(),
      if (_isEditing) _loadKitabData(),
    ]);
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _categoryService.getAllCategories(isActive: true);
      setState(() {
        _categories = categories;
      });
    } catch (e) {
      _showSnackBar('Ralat memuatkan kategori: ${e.toString()}', isError: true);
    }
  }

  Future<void> _loadKitabData() async {
    if (widget.kitabData != null) {
      final data = widget.kitabData!;
      _titleController.text = data['title'] ?? '';
      _authorController.text = data['author'] ?? '';
      _descriptionController.text = data['description'] ?? '';
      _totalPagesController.text = (data['total_pages'] ?? '').toString();
      _sortOrderController.text = (data['sort_order'] ?? '').toString();
      _selectedCategoryId = data['category_id'];
      _isPremium = data['is_premium'] ?? true;
      _isActive = data['is_active'] ?? true;
      _isEbookAvailable = data['is_ebook_available'] ?? false;
      _thumbnailUrl = data['thumbnail_url'];
      _pdfUrl = data['pdf_url'];

      // Load episodes jika ada
      if (widget.kitabId != null) {
        await _loadEpisodes();
      }
    }
  }

  Future<void> _loadEpisodes() async {
    try {
      final episodes = await _videoService.getKitabEpisodes(
        kitabId: widget.kitabId!,
        orderBy: 'part_number',
        ascending: true,
      );
      setState(() {
        _episodes = episodes;
      });
    } catch (e) {
      _showSnackBar('Ralat memuatkan episodes: ${e.toString()}', isError: true);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _descriptionController.dispose();
    _totalPagesController.dispose();
    _sortOrderController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickThumbnail() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 600,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedThumbnail = File(image.path);
        });
      }
    } catch (e) {
      _showSnackBar('Ralat memilih thumbnail: ${e.toString()}', isError: true);
    }
  }

  Future<void> _pickPdf() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        setState(() {
          _selectedPdf = File(result.files.single.path!);
        });
      }
    } catch (e) {
      _showSnackBar('Ralat memilih PDF: ${e.toString()}', isError: true);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      String? thumbnailUrl = _thumbnailUrl;
      String? pdfUrl = _pdfUrl;
      String? pdfStoragePath;
      int? pdfFileSize;

      Map<String, dynamic> result;

      if (_isEditing) {
        // Update existing kitab
        result = await _kitabService.updateKitab(
          kitabId: widget.kitabId!,
          title: _titleController.text.trim(),
          author: _authorController.text.trim().isEmpty 
              ? null : _authorController.text.trim(),
          description: _descriptionController.text.trim().isEmpty 
              ? null : _descriptionController.text.trim(),
          categoryId: _selectedCategoryId,
          thumbnailUrl: thumbnailUrl,
          isPremium: _isPremium,
          isActive: _isActive,
          isEbookAvailable: _isEbookAvailable,
          totalPages: int.tryParse(_totalPagesController.text),
          sortOrder: int.tryParse(_sortOrderController.text),
        );
        
        _showSnackBar('Kitab berjaya dikemaskini!');
      } else {
        // Create new kitab
        result = await _kitabService.createKitab(
          title: _titleController.text.trim(),
          author: _authorController.text.trim().isEmpty 
              ? null : _authorController.text.trim(),
          description: _descriptionController.text.trim().isEmpty 
              ? null : _descriptionController.text.trim(),
          categoryId: _selectedCategoryId,
          thumbnailUrl: thumbnailUrl,
          isPremium: _isPremium,
          isActive: _isActive,
          isEbookAvailable: _isEbookAvailable,
          totalPages: int.tryParse(_totalPagesController.text),
          sortOrder: int.tryParse(_sortOrderController.text),
        );
        
        _showSnackBar('Kitab berjaya ditambah!');
      }

      final kitabId = result['id'] as String;

      // Upload files if selected
      if (_selectedThumbnail != null) {
        thumbnailUrl = await _kitabService.uploadKitabThumbnail(_selectedThumbnail!, kitabId);
        await _kitabService.updateKitab(
          kitabId: kitabId,
          thumbnailUrl: thumbnailUrl,
        );
      }

      if (_selectedPdf != null) {
        pdfUrl = await _kitabService.uploadKitabPDF(_selectedPdf!, kitabId);
      }

      // Navigate back with success result
      Navigator.pop(context, result);
    } catch (e) {
      _showSnackBar('Ralat: ${e.toString()}', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Kitab' : 'Tambah Kitab'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.textLightColor,
          labelColor: AppTheme.textLightColor,
          unselectedLabelColor: AppTheme.textLightColor.withOpacity(0.7),
          tabs: const [
            Tab(icon: Icon(Icons.info), text: 'Maklumat'),
            Tab(icon: Icon(Icons.picture_as_pdf), text: 'Fail'),
            Tab(icon: Icon(Icons.video_library), text: 'Episode'),
          ],
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildInfoTab(),
                  _buildFilesTab(),
                  _buildEpisodesTab(),
                ],
              ),
            ),
            _buildSaveButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          _buildTextFormField(
            controller: _titleController,
            label: 'Tajuk Kitab',
            hint: 'Nama kitab',
            icon: Icons.book,
            isRequired: true,
          ),
          const SizedBox(height: 16),

          // Author
          _buildTextFormField(
            controller: _authorController,
            label: 'Pengarang',
            hint: 'Nama pengarang kitab',
            icon: Icons.person,
          ),
          const SizedBox(height: 16),

          // Category Dropdown
          _buildCategoryDropdown(),
          const SizedBox(height: 16),

          // Description
          _buildTextFormField(
            controller: _descriptionController,
            label: 'Deskripsi',
            hint: 'Penerangan ringkas tentang kitab',
            icon: Icons.description,
            maxLines: 4,
          ),
          const SizedBox(height: 16),

          // Total Pages
          _buildTextFormField(
            controller: _totalPagesController,
            label: 'Jumlah Halaman',
            hint: 'Bilangan halaman (untuk e-book)',
            icon: Icons.pages,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),

          // Sort Order
          _buildTextFormField(
            controller: _sortOrderController,
            label: 'Susunan',
            hint: 'Nombor untuk urutan paparan',
            icon: Icons.sort,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 24),

          // Status toggles
          _buildStatusToggles(),
        ],
      ),
    );
  }

  Widget _buildFilesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail section
          _buildFileSection(
            title: 'Thumbnail Kitab',
            description: 'Gambar cover yang akan dipaparkan (JPG/PNG, max 10MB)',
            currentFile: _thumbnailUrl,
            selectedFile: _selectedThumbnail,
            onPickFile: _pickThumbnail,
            isImage: true,
          ),
          const SizedBox(height: 32),

          // PDF section
          _buildFileSection(
            title: 'Fail PDF',
            description: 'Fail e-book dalam format PDF (max 50MB)',
            currentFile: _pdfUrl,
            selectedFile: _selectedPdf,
            onPickFile: _pickPdf,
            isImage: false,
          ),
        ],
      ),
    );
  }

  Widget _buildEpisodesTab() {
    return Column(
      children: [
        // Episodes header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: AppTheme.surfaceColor,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Episode Video (${_episodes.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddEpisodeDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Episode'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),

        // Episodes list
        Expanded(
          child: _episodes.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.video_library, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'Belum ada episode video',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Tekan "Tambah Episode" untuk mula',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _episodes.length,
                  onReorder: _reorderEpisodes,
                  itemBuilder: (context, index) {
                    final episode = _episodes[index];
                    return _buildEpisodeCard(episode, index, key: ValueKey(episode['id']));
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isRequired = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label + (isRequired ? ' *' : ''),
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: AppTheme.surfaceColor,
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: isRequired ? (value) {
        if (value == null || value.trim().isEmpty) {
          return '$label adalah wajib';
        }
        return null;
      } : null,
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCategoryId,
      decoration: InputDecoration(
        labelText: 'Kategori',
        prefixIcon: const Icon(Icons.category),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: AppTheme.surfaceColor,
      ),
      items: _categories.map((category) {
        return DropdownMenuItem<String>(
          value: category['id'],
          child: Text(category['name']),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedCategoryId = value;
        });
      },
      hint: const Text('Pilih kategori'),
    );
  }

  Widget _buildStatusToggles() {
    return Column(
      children: [
        _buildToggle(
          title: 'Kitab Premium',
          subtitle: _isPremium 
              ? 'Perlu langganan untuk akses' 
              : 'Percuma untuk semua pengguna',
          value: _isPremium,
          onChanged: (value) => setState(() => _isPremium = value),
          icon: _isPremium ? Icons.lock : Icons.lock_open,
        ),
        const SizedBox(height: 16),
        _buildToggle(
          title: 'E-book Tersedia',
          subtitle: _isEbookAvailable 
              ? 'Kitab boleh dibaca dalam format PDF' 
              : 'Hanya video tersedia',
          value: _isEbookAvailable,
          onChanged: (value) => setState(() => _isEbookAvailable = value),
          icon: _isEbookAvailable ? Icons.picture_as_pdf : Icons.video_library,
        ),
        const SizedBox(height: 16),
        _buildToggle(
          title: 'Status Aktif',
          subtitle: _isActive 
              ? 'Aktif - Boleh dilihat pengguna' 
              : 'Tidak Aktif - Tersembunyi',
          value: _isActive,
          onChanged: (value) => setState(() => _isActive = value),
          icon: _isActive ? Icons.visibility : Icons.visibility_off,
        ),
      ],
    );
  }

  Widget _buildToggle({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: value ? AppTheme.primaryColor : Colors.grey,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildFileSection({
    required String title,
    required String description,
    String? currentFile,
    File? selectedFile,
    required VoidCallback onPickFile,
    required bool isImage,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondaryColor,
          ),
        ),
        const SizedBox(height: 12),
        
        GestureDetector(
          onTap: onPickFile,
          child: Container(
            height: isImage ? 200 : 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: _buildFileDisplay(currentFile, selectedFile, isImage),
          ),
        ),
      ],
    );
  }

  Widget _buildFileDisplay(String? currentFile, File? selectedFile, bool isImage) {
    if (selectedFile != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isImage)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                selectedFile,
                height: 120,
                width: 120,
                fit: BoxFit.cover,
              ),
            )
          else
            const Icon(Icons.picture_as_pdf, size: 48, color: Colors.red),
          const SizedBox(height: 8),
          Text(
            selectedFile.path.split('/').last,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      );
    } else if (currentFile != null && currentFile.isNotEmpty) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isImage)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                currentFile,
                height: 120,
                width: 120,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.broken_image, size: 48);
                },
              ),
            )
          else
            const Icon(Icons.picture_as_pdf, size: 48, color: Colors.red),
          const SizedBox(height: 8),
          Text(
            isImage ? 'Thumbnail sedia ada' : 'PDF sedia ada',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
    } else {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isImage ? Icons.add_photo_alternate : Icons.upload_file,
            size: 48,
            color: Colors.grey,
          ),
          const SizedBox(height: 8),
          Text(
            isImage ? 'Ketuk untuk pilih thumbnail' : 'Ketuk untuk pilih PDF',
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      );
    }
  }

  Widget _buildEpisodeCard(Map<String, dynamic> episode, int index, {required Key key}) {
    return Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
          child: Text(
            '${episode['part_number']}',
            style: TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(episode['title']),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Duration: ${episode['duration_minutes'] ?? 0} min'),
            Row(
              children: [
                if (episode['is_preview'] == true)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'PREVIEW',
                      style: TextStyle(fontSize: 10, color: Colors.blue),
                    ),
                  ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (episode['is_active'] == true ? Colors.green : Colors.grey)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    episode['is_active'] == true ? 'AKTIF' : 'TIDAK AKTIF',
                    style: TextStyle(
                      fontSize: 10,
                      color: episode['is_active'] == true ? Colors.green : Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.drag_handle, color: Colors.grey),
            PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit),
                    title: Text('Edit'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete, color: Colors.red),
                    title: Text('Padam'),
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditEpisodeDialog(episode);
                } else if (value == 'delete') {
                  _deleteEpisode(episode['id']);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(top: BorderSide(color: AppTheme.borderColor)),
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitForm,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: AppTheme.textLightColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading 
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Text(
              _isEditing ? 'Kemaskini Kitab' : 'Simpan Kitab',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
      ),
    );
  }

  void _showAddEpisodeDialog() {
    _showEpisodeDialog();
  }

  void _showEditEpisodeDialog(Map<String, dynamic> episode) {
    _showEpisodeDialog(episode: episode);
  }

  void _showEpisodeDialog({Map<String, dynamic>? episode}) {
    final titleController = TextEditingController(text: episode?['title'] ?? '');
    final youtubeIdController = TextEditingController(text: episode?['youtube_video_id'] ?? '');
    final partNumberController = TextEditingController(
      text: episode?['part_number']?.toString() ?? '${_episodes.length + 1}'
    );
    bool isPreview = episode?['is_preview'] ?? false;
    bool isActive = episode?['is_active'] ?? true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(episode == null ? 'Tambah Episode' : 'Edit Episode'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Tajuk Episode *',
                    hintText: 'Contoh: Bab 1 - Pengenalan',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: youtubeIdController,
                  decoration: const InputDecoration(
                    labelText: 'YouTube Video ID *',
                    hintText: 'Contoh: dQw4w9WgXcQ',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: partNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Nombor Episode *',
                    hintText: '1, 2, 3...',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Episode Preview'),
                  subtitle: const Text('Boleh ditonton tanpa langganan'),
                  value: isPreview,
                  onChanged: (value) => setDialogState(() => isPreview = value),
                ),
                SwitchListTile(
                  title: const Text('Episode Aktif'),
                  subtitle: const Text('Boleh dilihat oleh pengguna'),
                  value: isActive,
                  onChanged: (value) => setDialogState(() => isActive = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => _saveEpisode(
                episodeId: episode?['id'],
                title: titleController.text,
                youtubeId: youtubeIdController.text,
                partNumber: int.tryParse(partNumberController.text) ?? 1,
                isPreview: isPreview,
                isActive: isActive,
              ),
              child: Text(episode == null ? 'Tambah' : 'Kemaskini'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveEpisode({
    String? episodeId,
    required String title,
    required String youtubeId,
    required int partNumber,
    required bool isPreview,
    required bool isActive,
  }) async {
    if (title.isEmpty || youtubeId.isEmpty) {
      _showSnackBar('Tajuk dan YouTube ID adalah wajib', isError: true);
      return;
    }

    try {
      if (widget.kitabId == null) {
        _showSnackBar('Sila simpan kitab terlebih dahulu', isError: true);
        return;
      }

      Navigator.pop(context); // Close dialog

      if (episodeId == null) {
        // Add new episode
        await _videoService.addEpisode(
          kitabId: widget.kitabId!,
          title: title,
          youtubeVideoId: youtubeId,
          partNumber: partNumber,
          isPreview: isPreview,
          isActive: isActive,
        );
        _showSnackBar('Episode berjaya ditambah!');
      } else {
        // Update existing episode
        await _videoService.updateEpisode(
          episodeId: episodeId,
          title: title,
          youtubeVideoId: youtubeId,
          partNumber: partNumber,
          isPreview: isPreview,
          isActive: isActive,
        );
        _showSnackBar('Episode berjaya dikemaskini!');
      }

      await _loadEpisodes(); // Refresh episodes list
    } catch (e) {
      _showSnackBar('Ralat menyimpan episode: ${e.toString()}', isError: true);
    }
  }

  Future<void> _deleteEpisode(String episodeId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam Episode'),
        content: const Text('Adakah anda pasti untuk memadam episode ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Padam'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _videoService.deleteEpisode(episodeId);
        _showSnackBar('Episode berjaya dipadam!');
        await _loadEpisodes();
      } catch (e) {
        _showSnackBar('Ralat memadam episode: ${e.toString()}', isError: true);
      }
    }
  }

  void _reorderEpisodes(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final episode = _episodes.removeAt(oldIndex);
      _episodes.insert(newIndex, episode);
    });

    // Update episode order in database
    if (widget.kitabId != null) {
      final episodeIds = _episodes.map((e) => e['id'] as String).toList();
      _videoService.reorderEpisodes(widget.kitabId!, episodeIds);
    }
  }
}
