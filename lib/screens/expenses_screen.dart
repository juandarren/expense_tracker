import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../database_helper.dart';
import '../models/expense_model.dart';
import '../models/tag_model.dart';
import 'add_edit_expense_screen.dart';

class ExpensesScreen extends StatefulWidget {
  final AppSettings settings;
  const ExpensesScreen({super.key, required this.settings});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _db           = DatabaseHelper();
  List<Expense> _expenses  = [];
  List<Tag>     _allTags   = [];
  int?          _filterTag;
  bool          _loading   = true;
  String        _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final expenses = await _db.getAllExpenses(filterTagId: _filterTag);
    final tags     = await _db.getAllTags();
    if (mounted) {
      setState(() {
        _expenses = expenses;
        _allTags  = tags;
        _loading  = false;
      });
    }
  }

  List<Expense> get _filtered {
    if (_searchQuery.isEmpty) return _expenses;
    final q = _searchQuery.toLowerCase();
    return _expenses.where((e) =>
        e.title.toLowerCase().contains(q) ||
        e.categoryName.toLowerCase().contains(q)).toList();
  }

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final isDark    = widget.settings.isDarkMode;
    final expenses  = _filtered;
    final totalAmt  = expenses.fold(0.0, (s, e) => s + e.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Semua Pengeluaran'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(110),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                // Search
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Cari pengeluaran...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.search, color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white.withAlpha(20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
                const SizedBox(height: 8),
                // Tag filter row
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip(null, 'Semua'),
                      ..._allTags.map((t) => _filterChip(t.id, t.name, t.color)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Total banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: isDark ? AppTheme.darkSurface : Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${expenses.length} transaksi',
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black45,
                        fontSize: 13)),
                Text(
                  'Total: ${widget.settings.formatAmount(totalAmt)}',
                  style: const TextStyle(
                      color: AppTheme.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : expenses.isEmpty
                    ? _emptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: expenses.length,
                        itemBuilder: (_, i) {
                          final e = expenses[i];
                          return _buildExpenseCard(e, isDark);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'exp_fab',
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddEditExpenseScreen(settings: widget.settings),
            ),
          );
          _loadData();
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }

  Widget _filterChip(int? tagId, String label, [String color = '#6C63FF']) {
    final isSelected = _filterTag == tagId;
    final c = _hexColor(color);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label,
            style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 12)),
        selected: isSelected,
        onSelected: (_) {
          setState(() => _filterTag = tagId);
          _loadData();
        },
        backgroundColor: Colors.white.withAlpha(15),
        selectedColor: c,
        checkmarkColor: Colors.white,
        side: BorderSide(color: Colors.white.withAlpha(40)),
      ),
    );
  }

  Widget _buildExpenseCard(Expense e, bool isDark) {
    final catColor = _hexColor(e.categoryColor);
    final dateStr  = DateFormat('d MMM yyyy').format(
        DateTime.tryParse(e.date) ?? DateTime.now());

    return Dismissible(
      key: Key('exp_${e.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppTheme.danger,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Hapus Pengeluaran'),
            content: Text('Hapus "${e.title}"?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal')),
              TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Hapus')),
            ],
          ),
        );
      },
      onDismissed: (_) async {
        await _db.deleteExpense(e.id!);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${e.title}" dihapus')),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(isDark ? 40 : 15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddEditExpenseScreen(
                    settings: widget.settings, expense: e),
              ),
            );
            _loadData();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: catColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(e.categoryIcon,
                        style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text('${e.categoryName} · $dateStr',
                          style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.white54
                                  : Colors.black45)),
                      if (e.tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 3,
                            children: e.tags
                                .map((t) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _hexColor(t.color).withAlpha(30),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                            color: _hexColor(t.color)
                                                .withAlpha(80)),
                                      ),
                                      child: Text(t.name,
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: _hexColor(t.color))),
                                    ))
                                .toList(),
                          ),
                        ),
                      if (e.note != null && e.note!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(e.note!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.black38,
                                  fontStyle: FontStyle.italic)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  widget.settings.formatAmount(e.amount),
                  style: const TextStyle(
                      color: AppTheme.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.receipt_long_rounded,
                size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text('Tidak ada pengeluaran',
                style: TextStyle(color: Colors.grey.shade500)),
            const SizedBox(height: 6),
            Text(
              _filterTag != null
                  ? 'Coba hapus filter tag'
                  : 'Tekan + untuk menambah',
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade400),
            ),
          ],
        ),
      );
}
