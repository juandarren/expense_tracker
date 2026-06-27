import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../database_helper.dart';
import '../models/category_model.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _db = DatabaseHelper();
  List<Category> _categories = [];
  bool _loading = true;

  // Preset emoji options
  static const List<String> _emojiOptions = [
    '🍔','🍕','🍜','☕','🛍️','🚗','🚌','✈️','💊','💪',
    '🎮','🎬','🎵','📚','📱','💻','🏠','💡','💧','📦',
    '💰','💳','🎁','⚽','🏋️','🌍','👔','👗','🐾','🌸',
  ];

  static const List<String> _colorOptions = [
    '#FF6B6B','#FF8E53','#FDCB6E','#00B894','#00D2FF',
    '#6C63FF','#A29BFE','#FD79A8','#55EFC4','#74B9FF',
    '#636E72','#2D3436','#E17055','#0984E3','#6D5BBA',
  ];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _loading = true);
    final cats = await _db.getAllCategories();
    if (mounted) setState(() { _categories = cats; _loading = false; });
  }

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  void _showForm({Category? category}) {
    final nameCtrl = TextEditingController(text: category?.name ?? '');
    String selectedEmoji = category?.icon  ?? '📁';
    String selectedColor = category?.color ?? '#6C63FF';
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Container(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withAlpha(80),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    category == null ? '➕ Tambah Kategori' : '✏️ Edit Kategori',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  // Name Field
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kategori',
                      prefixIcon: Icon(Icons.category_rounded),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Nama tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),

                  // Emoji Picker
                  const Text('Pilih Ikon', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Container(
                    height: 100,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.withAlpha(60)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: GridView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(8),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                      ),
                      itemCount: _emojiOptions.length,
                      itemBuilder: (_, i) {
                        final emoji = _emojiOptions[i];
                        final isSelected = emoji == selectedEmoji;
                        return GestureDetector(
                          onTap: () => setModal(() => selectedEmoji = emoji),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? _hexColor(selectedColor).withAlpha(50)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: isSelected
                                  ? Border.all(color: _hexColor(selectedColor))
                                  : null,
                            ),
                            child: Center(
                              child: Text(emoji, style: const TextStyle(fontSize: 20)),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Color Picker
                  const Text('Pilih Warna', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _colorOptions.map((hex) {
                      final isSelected = hex == selectedColor;
                      return GestureDetector(
                        onTap: () => setModal(() => selectedColor = hex),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: isSelected ? 36 : 30,
                          height: isSelected ? 36 : 30,
                          decoration: BoxDecoration(
                            color: _hexColor(hex),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(color: Colors.white, width: 3)
                                : null,
                            boxShadow: isSelected
                                ? [BoxShadow(color: _hexColor(hex).withAlpha(80), blurRadius: 8)]
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(Icons.check, color: Colors.white, size: 14)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Preview
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _hexColor(selectedColor).withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _hexColor(selectedColor).withAlpha(80)),
                    ),
                    child: Row(
                      children: [
                        Text(selectedEmoji, style: const TextStyle(fontSize: 28)),
                        const SizedBox(width: 12),
                        Text(
                          nameCtrl.text.isEmpty ? 'Preview Kategori' : nameCtrl.text,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _hexColor(selectedColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: Icon(category == null ? Icons.add : Icons.save),
                      label: Text(category == null ? 'Tambah' : 'Simpan'),
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final cat = Category(
                          id:    category?.id,
                          name:  nameCtrl.text.trim(),
                          icon:  selectedEmoji,
                          color: selectedColor,
                        );
                        if (category == null) {
                          await _db.insertCategory(cat);
                        } else {
                          await _db.updateCategory(cat);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        _loadCategories();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteCategory(Category cat) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Hapus kategori "${cat.name}"? Pengeluaran dengan kategori ini tidak dapat dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _db.deleteCategory(cat.id!);
      _loadCategories();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _categories.isEmpty
              ? _emptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _categories.length,
                  itemBuilder: (_, i) => _CategoryTile(
                    category: _categories[i],
                    onEdit:   () => _showForm(category: _categories[i]),
                    onDelete: () => _deleteCategory(_categories[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'cat_fab',
        onPressed: () => _showForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📁', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text('Belum ada kategori',
                style: TextStyle(color: Colors.grey.shade500)),
          ],
        ),
      );
}

class _CategoryTile extends StatelessWidget {
  final Category   category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryTile({
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final color = _hexColor(category.color);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(child: Text(category.icon, style: const TextStyle(fontSize: 22))),
        ),
        title: Text(category.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(category.color,
            style: TextStyle(color: color, fontSize: 11)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_rounded, size: 20, color: AppTheme.primary),
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_rounded, size: 20, color: AppTheme.danger),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
