import 'package:flutter/material.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/models/kitab.dart';
import '../../../core/models/category.dart';
import '../../../core/theme/app_theme.dart';

class InlineKitabFormDialog extends StatefulWidget {
  final Kitab? kitab; // null for create, provided for edit
  final VoidCallback onSaved;

  const InlineKitabFormDialog({
    super.key,
    this.kitab,
    required this.onSaved,
  });

  @override
  State<InlineKitabFormDialog> createState() => _InlineKitabFormDialogState();
}

class _InlineKitabFormDialogState extends State<InlineKitabFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _pdfUrlController = TextEditingController();
  final _videoIdController = TextEditingController();
  final _videoUrlController = TextEditingController();
  final _thumbnailUrlController = TextEditingController();
  final _durationController = TextEditingController();
  final _totalPagesController = TextEditingController();

  List<Category> _categories = [];
  String? _selectedCategoryId;
  bool _isPremium = true;
  bool _isActive = true;
  bool _isLoading = false;
  bool _isSubmitting = false;

  bool get _isEditMode => widget.kitab != null;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    if (_isEditMode) {
      _populateForm();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _descriptionController.dispose();
    _pdfUrlController.dispose();
    _videoIdController.dispose();
    _videoUrlController.dispose();
    _thumbnailUrlController.dispose();
    _durationController.dispose();
    _totalPagesController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      setState(() => _isLoading = true);
      final categories = await SupabaseService.getActiveCategories();
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ralat memuatkan kategori: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _populateForm() {
    final kitab = widget.kitab!;
    _titleController.text = kitab.title;
    _authorController.text = kitab.author ?? '';
    _descriptionController.text = kitab.description ?? '';
    _pdfUrlController.text = kitab.pdfUrl ?? '';
    _videoIdController.text = kitab.youtubeVideoId ?? '';
    _videoUrlController.text = kitab.youtubeVideoUrl ?? '';
    _thumbnailUrlController.text = kitab.thumbnailUrl ?? '';
    _durationController.text = kitab.durationMinutes?.toString() ?? '';
    _totalPagesController.text = kitab.totalPages?.toString() ?? '';
    _selectedCategoryId = kitab.categoryId;
    _isPremium = kitab.isPremium;
    _isActive = kitab.isActive;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isEditMode ? Icons.edit : Icons.add,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isEditMode ? 'Edit Kitab' : 'Tambah Kitab Baru',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            // Form Content
            Expanded(
              child: _isLoading ? _buildLoadingState() : _buildForm(),
            ),
            // Action Buttons
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : Text(_isEditMode ? 'Kemaskini' : 'Simpan'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Memuatkan form...'),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Basic Information Section
            _buildSectionHeader('Maklumat Asas', Icons.info),
            _buildTextField(
              controller: _titleController,
              label: 'Tajuk Kitab',
              required: true,
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _authorController,
              label: 'Pengarang',
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _descriptionController,
              label: 'Penerangan',
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            _buildCategoryDropdown(),
            
            const SizedBox(height: 24),
            
            // Media Content Section
            _buildSectionHeader('Kandungan Media', Icons.video_library),
            _buildTextField(
              controller: _videoIdController,
              label: 'YouTube Video ID',
              hint: 'cth: dQw4w9WgXcQ',
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _videoUrlController,
              label: 'YouTube Video URL',
              hint: 'cth: https://www.youtube.com/watch?v=dQw4w9WgXcQ',
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _pdfUrlController,
              label: 'URL PDF',
              hint: 'cth: https://example.com/kitab.pdf',
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _thumbnailUrlController,
              label: 'URL Thumbnail',
              hint: 'cth: https://img.youtube.com/vi/dQw4w9WgXcQ/maxresdefault.jpg',
            ),
            
            const SizedBox(height: 24),
            
            // Additional Information Section
            _buildSectionHeader('Maklumat Tambahan', Icons.settings),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _durationController,
                    label: 'Tempoh Video (minit)',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    controller: _totalPagesController,
                    label: 'Jumlah Halaman PDF',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Settings Section
            _buildSectionHeader('Tetapan', Icons.tune),
            _buildSwitchTile(
              'Kandungan Premium',
              'Pengguna perlu langganan untuk akses',
              _isPremium,
              (value) => setState(() => _isPremium = value),
            ),
            const SizedBox(height: 8),
            _buildSwitchTile(
              'Aktif',
              'Kitab akan dipaparkan kepada pengguna',
              _isActive,
              (value) => setState(() => _isActive = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Divider(color: AppTheme.primaryColor.withOpacity(0.3)),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppTheme.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: required
          ? (value) => value?.isEmpty == true ? '$label diperlukan' : null
          : null,
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCategoryId,
      decoration: InputDecoration(
        labelText: 'Kategori',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppTheme.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      items: _categories.map((category) {
        return DropdownMenuItem(
          value: category.id,
          child: Text(category.name),
        );
      }).toList(),
      onChanged: (value) {
        setState(() => _selectedCategoryId = value);
      },
      validator: (value) => value == null ? 'Kategori diperlukan' : null,
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: SwitchListTile(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: AppTheme.textSecondaryColor,
            fontSize: 12,
          ),
        ),
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final kitabData = {
        'title': _titleController.text.trim(),
        'author': _authorController.text.trim().isEmpty 
            ? null : _authorController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty 
            ? null : _descriptionController.text.trim(),
        'category_id': _selectedCategoryId,
        'pdf_url': _pdfUrlController.text.trim().isEmpty 
            ? null : _pdfUrlController.text.trim(),
        'youtube_video_id': _videoIdController.text.trim().isEmpty 
            ? null : _videoIdController.text.trim(),
        'youtube_video_url': _videoUrlController.text.trim().isEmpty 
            ? null : _videoUrlController.text.trim(),
        'thumbnail_url': _thumbnailUrlController.text.trim().isEmpty 
            ? null : _thumbnailUrlController.text.trim(),
        'is_premium': _isPremium,
        'duration_minutes': _durationController.text.trim().isEmpty 
            ? null : int.tryParse(_durationController.text.trim()),
        'total_pages': _totalPagesController.text.trim().isEmpty 
            ? null : int.tryParse(_totalPagesController.text.trim()),
        'is_active': _isActive,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (_isEditMode) {
        await SupabaseService.from('kitab')
            .update(kitabData)
            .eq('id', widget.kitab!.id);
      } else {
        // Set sort order for new kitab
        final result = await SupabaseService.from('kitab')
            .select('sort_order')
            .order('sort_order', ascending: false)
            .limit(1);
        
        final nextSortOrder = result.isEmpty ? 0 : ((result[0]['sort_order'] as int? ?? 0) + 1);
        
        kitabData['sort_order'] = nextSortOrder;
        kitabData['created_at'] = DateTime.now().toIso8601String();
        
        await SupabaseService.from('kitab').insert(kitabData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode ? 'Kitab berjaya dikemaskini' : 'Kitab berjaya ditambah'),
            backgroundColor: Colors.green,
          ),
        );
        
        Navigator.pop(context);
        widget.onSaved();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ralat menyimpan: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
