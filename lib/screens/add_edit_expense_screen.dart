import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../database_helper.dart';
import '../models/expense_model.dart';
import '../models/category_model.dart';
import '../models/tag_model.dart';

class AddEditExpenseScreen extends StatefulWidget {
  final AppSettings settings;
  final Expense? expense; // null = add mode

  const AddEditExpenseScreen({
    super.key,
    required this.settings,
    this.expense,
  });

  @override
  State<AddEditExpenseScreen> createState() => _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends State<AddEditExpenseScreen> {
  final _db      = DatabaseHelper();
  final _formKey = GlobalKey<FormState>();

  final _titleCtrl  = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl   = TextEditingController();

  List<Category> _categories    = [];
  List<Tag>      _allTags       = [];
  Set<int>       _selectedTagIds = {};
  int?           _selectedCategoryId;
  DateTime       _selectedDate  = DateTime.now();
  bool           _loading       = true;
  bool           _saving        = false;

  bool get _isEdit => widget.expense != null;

  @override
  void initState() {
    super.initState();
    _initForm();
  }

  Future<void> _initForm() async {
    final cats = await _db.getAllCategories();
    final tags = await _db.getAllTags();

    if (!mounted) return;
    setState(() {
      _categories = cats;
      _allTags    = tags;
      _loading    = false;
    });

    if (_isEdit) {
      final e = widget.expense!;
      _titleCtrl.text  = e.title;
      _amountCtrl.text = e.amount.toStringAsFixed(0);
      _noteCtrl.text   = e.note ?? '';
      _selectedCategoryId = e.categoryId;
      _selectedDate       = DateTime.tryParse(e.date) ?? DateTime.now();
      _selectedTagIds     = e.tags.map((t) => t.id!).toSet();
    } else if (cats.isNotEmpty) {
      _selectedCategoryId = cats.first.id;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppTheme.primary,
            onPrimary: Colors.white,
            surface: AppTheme.darkCard,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kategori terlebih dahulu')),
      );
      return;
    }

    setState(() => _saving = true);

    final expense = Expense(
      id:         widget.expense?.id,
      title:      _titleCtrl.text.trim(),
      amount:     double.parse(_amountCtrl.text.replaceAll(',', '')),
      categoryId: _selectedCategoryId!,
      date:       DateFormat('yyyy-MM-dd').format(_selectedDate),
      note:       _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );

    if (_isEdit) {
      await _db.updateExpense(expense, _selectedTagIds.toList());
    } else {
      await _db.insertExpense(expense, _selectedTagIds.toList());
    }

    if (mounted) Navigator.pop(context);
  }

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.settings.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Pengeluaran' : 'Tambah Pengeluaran'),
        actions: [
          if (!_saving)
            TextButton(
              onPressed: _save,
              child: const Text('Simpan',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            )
          else
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Title ─────────────────────────────────
                    _label('Judul Pengeluaran'),
                    TextFormField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Mis: Makan siang',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Judul wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    // ── Amount ────────────────────────────────
                    _label('Jumlah (${widget.settings.currency})'),
                    TextFormField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: '0',
                        prefixIcon: const Icon(Icons.attach_money_rounded),
                        prefixText: '${widget.settings.currency} ',
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Jumlah wajib diisi';
                        final d = double.tryParse(v.replaceAll(',', ''));
                        if (d == null || d <= 0) return 'Masukkan jumlah valid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // ── Category ──────────────────────────────
                    _label('Kategori'),
                    _categories.isEmpty
                        ? const Text('Belum ada kategori. Tambahkan di tab Kategori.',
                            style: TextStyle(color: AppTheme.warning))
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.darkCard : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: isDark
                                      ? AppTheme.darkBorder
                                      : const Color(0xFFDDE1E7)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: _selectedCategoryId,
                                isExpanded: true,
                                dropdownColor: isDark
                                    ? AppTheme.darkCard
                                    : Colors.white,
                                hint: const Text('Pilih kategori'),
                                items: _categories
                                    .map((c) => DropdownMenuItem<int>(
                                          value: c.id,
                                          child: Row(
                                            children: [
                                              Text(c.icon,
                                                  style: const TextStyle(
                                                      fontSize: 20)),
                                              const SizedBox(width: 10),
                                              Text(c.name),
                                            ],
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedCategoryId = v),
                              ),
                            ),
                          ),
                    const SizedBox(height: 16),

                    // ── Date ──────────────────────────────────
                    _label('Tanggal'),
                    GestureDetector(
                      onTap: _pickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 16),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: isDark
                                  ? AppTheme.darkBorder
                                  : const Color(0xFFDDE1E7)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                size: 18, color: AppTheme.primary),
                            const SizedBox(width: 12),
                            Text(
                              DateFormat('EEEE, d MMMM yyyy').format(_selectedDate),
                              style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black87),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Tags (multi-select) ────────────────────
                    _label('Tags (pilih beberapa)'),
                    _allTags.isEmpty
                        ? const Text(
                            'Belum ada tag. Tambahkan di tab Tags.',
                            style: TextStyle(color: AppTheme.warning))
                        : Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.darkCard : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: isDark
                                      ? AppTheme.darkBorder
                                      : const Color(0xFFDDE1E7)),
                            ),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _allTags.map((tag) {
                                final isSelected =
                                    _selectedTagIds.contains(tag.id);
                                final c = _hexColor(tag.color);
                                return FilterChip(
                                  label: Text(tag.name,
                                      style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : c,
                                          fontSize: 12)),
                                  selected: isSelected,
                                  onSelected: (v) {
                                    setState(() {
                                      if (v) {
                                        _selectedTagIds.add(tag.id!);
                                      } else {
                                        _selectedTagIds.remove(tag.id);
                                      }
                                    });
                                  },
                                  backgroundColor: c.withAlpha(20),
                                  selectedColor: c,
                                  checkmarkColor: Colors.white,
                                  side: BorderSide(color: c.withAlpha(80)),
                                );
                              }).toList(),
                            ),
                          ),
                    const SizedBox(height: 16),

                    // ── Note ──────────────────────────────────
                    _label('Catatan (opsional)'),
                    TextFormField(
                      controller: _noteCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Tambahkan catatan...',
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 40),
                          child: Icon(Icons.notes_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // ── Save Button ────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Icon(_isEdit ? Icons.save : Icons.add_rounded),
                        label: Text(
                          _isEdit ? 'Simpan Perubahan' : 'Tambah Pengeluaran',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary)),
      );
}
