import 'package:flutter/material.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/models/kitab.dart';
import '../../../core/models/category.dart';
import '../../../core/theme/app_theme.dart';

class AdminContentFormScreen extends StatefulWidget {
  final Kitab? kitab; // null for create, provided for edit

  const AdminContentFormScreen({
    super.key,
    this.kitab,
  });

  @override
  State<AdminContentFormScreen> createState() => _AdminContentFormScreenState();
}

class _AdminContentFormScreenState extends State<AdminContentFormScreen> {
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ralat memuatkan kategori: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Kitab' : 'Tambah Kitab'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        actions: [
          if (_isEditMode)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteKitab,
              tooltip: 'Padam',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildForm(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSubmitting ? null : _submitForm,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textLightColor,
        icon: _isSubmitting 
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.save),
        label: Text(_isSubmitting ? 'Menyimpan...' : 'Simpan'),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection(
              'Maklumat Asas',
              [
                _buildTextField(
                  controller: _titleController,
                  label: 'Tajuk Kitab',
                  required: true,
                  maxLines: 2,
                ),
                _buildTextField(
                  controller: _authorController,
                  label: 'Pengarang',
                ),
                _buildTextField(
                  controller: _descriptionController,
                  label: 'Penerangan',
                  maxLines: 4,
                ),
                _buildCategoryDropdown(),
              ],
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Kandungan Media',
              [
                _buildTextField(
                  controller: _videoIdController,
                  label: 'YouTube Video ID',
                  hint: 'cth: dQw4w9WgXcQ',
                ),
                _buildTextField(
                  controller: _videoUrlController,
                  label: 'YouTube Video URL (penuh)',
                  hint: 'cth: https://www.youtube.com/watch?v=dQw4w9WgXcQ',
                ),
                _buildTextField(
                  controller: _pdfUrlController,
                  label: 'URL PDF',
                  hint: 'cth: https://example.com/kitab.pdf',
                ),
                _buildTextField(
                  controller: _thumbnailUrlController,
                  label: 'URL Thumbnail',
                  hint: 'cth: https://img.youtube.com/vi/dQw4w9WgXcQ/maxresdefault.jpg',
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Maklumat Tambahan',
              [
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
                _buildSwitchTile(
                  'Kandungan Premium',
                  'Pengguna perlu langganan untuk akses',
                  _isPremium,
                  (value) => setState(() => _isPremium = value),
                ),
                _buildSwitchTile(
                  'Aktif',
                  'Kitab akan dipaparkan kepada pengguna',
                  _isActive,
                  (value) => setState(() => _isActive = value),
                ),
              ],
            ),
            const SizedBox(height: 100), // Space for FAB
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...children,
      ],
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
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
            borderSide: BorderSide(color: AppTheme.primaryColor),
          ),
        ),
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: required
            ? (value) => value?.isEmpty == true ? '$label diperlukan' : null
            : null,
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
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
            borderSide: BorderSide(color: AppTheme.primaryColor),
          ),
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
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: SwitchListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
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
        await SupabaseService.from('kitab').insert(kitabData);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode ? 'Kitab berjaya dikemaskini' : 'Kitab berjaya ditambah'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ralat menyimpan: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _deleteKitab() async {
    if (!_isEditMode) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam Kitab'),
        content: Text('Adakah anda pasti untuk memadam "${widget.kitab!.title}"?'),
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
        await SupabaseService.from('kitab').delete().eq('id', widget.kitab!.id);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kitab berjaya dipadam'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).pop(true);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ralat memadam: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}