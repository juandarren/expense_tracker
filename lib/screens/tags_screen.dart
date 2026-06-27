import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../database_helper.dart';
import '../models/tag_model.dart';

class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});

  @override
  State<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> {
  final _db = DatabaseHelper();
  List<Tag> _tags   = [];
  bool      _loading = true;

  static const List<String> _colorOptions = [
    '#FF4757','#FF6B81','#FFA502','#ECCC68','#2ED573',
    '#1E90FF','#70A1FF','#5352ED','#A29BFE','#FF6348',
    '#747D8C','#2F3542','#00D2D3','#1DD1A1','#F368E0',
  ];

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    setState(() => _loading = true);
    final tags = await _db.getAllTags();
    if (mounted) setState(() { _tags = tags; _loading = false; });
  }

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  void _showForm({Tag? tag}) {
    final nameCtrl = TextEditingController(text: tag?.name ?? '');
    String selectedColor = tag?.color ?? '#FF4757';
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
                    tag == null ? '🏷️ Tambah Tag' : '✏️ Edit Tag',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Tag',
                      prefixIcon: Icon(Icons.label_rounded),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Nama tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),

                  const Text('Pilih Warna', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _colorOptions.map((hex) {
                      final isSelected = hex == selectedColor;
                      return GestureDetector(
                        onTap: () => setModal(() => selectedColor = hex),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: isSelected ? 40 : 34,
                          height: isSelected ? 40 : 34,
                          decoration: BoxDecoration(
                            color: _hexColor(hex),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(color: Colors.white, width: 3)
                                : null,
                            boxShadow: isSelected
                                ? [BoxShadow(color: _hexColor(hex).withAlpha(100), blurRadius: 10)]
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(Icons.check, color: Colors.white, size: 16)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Preview
                  Row(
                    children: [
                      const Text('Preview: ', style: TextStyle(fontSize: 13)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: _hexColor(selectedColor),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          nameCtrl.text.isEmpty ? 'Tag Preview' : nameCtrl.text,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: Icon(tag == null ? Icons.add : Icons.save),
                      label: Text(tag == null ? 'Tambah' : 'Simpan'),
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final t = Tag(
                          id:    tag?.id,
                          name:  nameCtrl.text.trim(),
                          color: selectedColor,
                        );
                        if (tag == null) {
                          await _db.insertTag(t);
                        } else {
                          await _db.updateTag(t);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        _loadTags();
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

  Future<void> _deleteTag(Tag tag) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Tag'),
        content: Text('Hapus tag "${tag.name}"?'),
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
      await _db.deleteTag(tag.id!);
      _loadTags();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tags')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tags.isEmpty
              ? _emptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _tags.length,
                  itemBuilder: (_, i) {
                    final tag   = _tags[i];
                    final color = _hexColor(tag.color);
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
                            color: color,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.label_rounded,
                              color: Colors.white, size: 22),
                        ),
                        title: Text(tag.name,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(tag.name,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_rounded,
                                  size: 20, color: AppTheme.primary),
                              onPressed: () => _showForm(tag: tag),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_rounded,
                                  size: 20, color: AppTheme.danger),
                              onPressed: () => _deleteTag(tag),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'tag_fab',
        onPressed: () => _showForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Tag'),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.label_off_rounded, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text('Belum ada tag', style: TextStyle(color: Colors.grey.shade500)),
          ],
        ),
      );
}
