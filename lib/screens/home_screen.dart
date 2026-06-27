import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../database_helper.dart';
import '../models/expense_model.dart';
import '../models/tag_model.dart';
import 'add_edit_expense_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppSettings settings;
  const HomeScreen({super.key, required this.settings});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseHelper();
  List<Expense> _expenses    = [];
  List<Tag>     _allTags     = [];
  int?          _selectedTagId;
  double        _monthlySpent = 0;
  bool          _loading      = true;
  final String  _currentMonth = DateFormat('yyyy-MM').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_refresh);
    _loadData();
  }

  @override
  void dispose() {
    widget.settings.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => _loadData();

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final expenses     = await _db.getAllExpenses(filterTagId: _selectedTagId);
    final allTags      = await _db.getAllTags();
    final monthlySpent = await _db.getTotalExpenseByMonth(_currentMonth);
    if (mounted) {
      setState(() {
        _expenses     = expenses;
        _allTags      = allTags;
        _monthlySpent = monthlySpent;
        _loading      = false;
      });
    }
  }

  // Group expenses by date
  Map<String, List<Expense>> _groupByDate(List<Expense> expenses) {
    final map = <String, List<Expense>>{};
    for (final e in expenses) {
      map.putIfAbsent(e.date, () => []).add(e);
    }
    return map;
  }

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final isDark   = widget.settings.isDarkMode;
    final budget   = widget.settings.monthlyBudget;
    final progress = budget > 0 ? (_monthlySpent / budget).clamp(0.0, 1.0) : 0.0;
    final remaining = budget - _monthlySpent;
    final grouped  = _groupByDate(_expenses);
    final dateKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final totalAll = _expenses.fold(0.0, (s, e) => s + e.amount);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App Bar ────────────────────────────────
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF6C63FF), Color(0xFF3F3D56)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Selamat datang 👋',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 13)),
                                const SizedBox(height: 4),
                                const Text('Expense Tracker',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Text(
                              DateFormat('MMM yyyy').format(DateTime.now()),
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Budget Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(20),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: Colors.white.withAlpha(30), width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Budget Bulanan',
                                      style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: progress >= 1.0
                                          ? AppTheme.danger.withAlpha(80)
                                          : AppTheme.success.withAlpha(80),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      progress >= 1.0
                                          ? '⚠️ Over Budget'
                                          : '✅ On Track',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 10),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.settings.formatAmount(_monthlySpent),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'dari ${widget.settings.formatAmount(budget)}',
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 12),
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  backgroundColor:
                                      Colors.white.withAlpha(30),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    progress >= 1.0
                                        ? AppTheme.danger
                                        : AppTheme.success,
                                  ),
                                  minHeight: 8,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                remaining >= 0
                                    ? 'Sisa: ${widget.settings.formatAmount(remaining)}'
                                    : 'Lebih: ${widget.settings.formatAmount(-remaining)}',
                                style: TextStyle(
                                  color: remaining >= 0
                                      ? Colors.white70
                                      : AppTheme.danger,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              title: const Text('Expense Tracker',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ),

          // ── Tag Filter Chips ───────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Filter by Tag',
                      style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(null, 'Semua', '#6C63FF'),
                        ..._allTags.map(
                            (t) => _buildFilterChip(t.id, t.name, t.color)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Summary Row ─────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _summaryCard('Total Pengeluaran',
                      widget.settings.formatAmount(totalAll), AppTheme.danger),
                  const SizedBox(width: 12),
                  _summaryCard('Jumlah Transaksi',
                      '${_expenses.length} item', AppTheme.primary),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // ── Expense List ────────────────────────────
          if (_loading)
            const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()))
          else if (_expenses.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.receipt_long_rounded,
                        size: 64,
                        color: isDark ? Colors.white24 : Colors.black12),
                    const SizedBox(height: 12),
                    Text('Belum ada pengeluaran',
                        style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black38)),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final dateKey = dateKeys[i];
                  final dayExpenses = grouped[dateKey]!;
                  final dayTotal =
                      dayExpenses.fold(0.0, (s, e) => s + e.amount);
                  final parsedDate = DateTime.tryParse(dateKey);
                  final dateLabel = parsedDate != null
                      ? DateFormat('EEEE, d MMM yyyy').format(parsedDate)
                      : dateKey;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(dateLabel,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.black45)),
                            Text(widget.settings.formatAmount(dayTotal),
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.danger)),
                          ],
                        ),
                      ),
                      ...dayExpenses.map((e) => _ExpenseCard(
                            expense: e,
                            settings: widget.settings,
                            onEdit: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddEditExpenseScreen(
                                    settings: widget.settings,
                                    expense: e,
                                  ),
                                ),
                              );
                              _loadData();
                            },
                            onDelete: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Hapus Pengeluaran'),
                                  content: Text(
                                      'Hapus "${e.title}"?'),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Batal')),
                                    TextButton(
                                        style: TextButton.styleFrom(
                                            foregroundColor: AppTheme.danger),
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('Hapus')),
                                  ],
                                ),
                              );
                              if (confirm == true) {
                                await _db.deleteExpense(e.id!);
                                _loadData();
                              }
                            },
                          )),
                      const SizedBox(height: 4),
                    ],
                  );
                },
                childCount: dateKeys.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home_fab',
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  AddEditExpenseScreen(settings: widget.settings),
            ),
          );
          _loadData();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
    );
  }

  Widget _buildFilterChip(int? tagId, String label, String color) {
    final isSelected = _selectedTagId == tagId;
    final c = _hexColor(color);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label,
            style: TextStyle(
                color: isSelected ? Colors.white : c,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.normal)),
        selected: isSelected,
        onSelected: (_) {
          setState(() => _selectedTagId = tagId);
          _loadData();
        },
        backgroundColor: c.withAlpha(20),
        selectedColor: c,
        checkmarkColor: Colors.white,
        side: BorderSide(color: c.withAlpha(80)),
      ),
    );
  }

  Widget _summaryCard(String label, String value, Color color) {
    final isDark = widget.settings.isDarkMode;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : Colors.black45)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color)),
          ],
        ),
      ),
    );
  }
}

// ── Expense Card Widget ────────────────────────────────────────────────────────
class _ExpenseCard extends StatelessWidget {
  final Expense    expense;
  final AppSettings settings;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ExpenseCard({
    required this.expense,
    required this.settings,
    required this.onEdit,
    required this.onDelete,
  });

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = settings.isDarkMode;
    final catColor = _hexColor(expense.categoryColor);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: catColor.withAlpha(30),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(expense.categoryIcon, style: const TextStyle(fontSize: 22)),
          ),
        ),
        title: Text(
          expense.title,
          style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: isDark ? Colors.white : Colors.black87),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(expense.categoryName,
                style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : Colors.black45)),
            if (expense.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 4,
                  children: expense.tags
                      .map((t) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: _hexColor(t.color).withAlpha(30),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: _hexColor(t.color).withAlpha(80)),
                            ),
                            child: Text(t.name,
                                style: TextStyle(
                                    fontSize: 10,
                                    color: _hexColor(t.color))),
                          ))
                      .toList(),
                ),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              settings.formatAmount(expense.amount),
              style: const TextStyle(
                  color: AppTheme.danger,
                  fontWeight: FontWeight.bold,
                  fontSize: 13),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: onEdit,
                  child: const Icon(Icons.edit_rounded,
                      size: 16, color: AppTheme.primary),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onDelete,
                  child: const Icon(Icons.delete_rounded,
                      size: 16, color: AppTheme.danger),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
