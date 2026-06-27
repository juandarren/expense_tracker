import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../services/api_service.dart';
import '../services/sync_service.dart';
import '../models/expense_model.dart';
import '../models/category_model.dart';
import '../models/tag_model.dart';

// ============================================================
//  ApiExpensesScreen  –  Expense list via REST API (PHP/MySQL)
//  Features:
//    1. GET  – tampilkan semua expense
//    2. POST – tambah expense baru (bottom sheet form)
//    3. DELETE – swipe-to-delete + konfirmasi dialog
//    4. Loading indicator (CircularProgressIndicator)
//    5. Error handling (Snackbar)
//    6. Empty state jika tidak ada data
// ============================================================

class ApiExpensesScreen extends StatefulWidget {
  final AppSettings settings;
  const ApiExpensesScreen({super.key, required this.settings});

  @override
  State<ApiExpensesScreen> createState() => _ApiExpensesScreenState();
}

class _ApiExpensesScreenState extends State<ApiExpensesScreen>
    with SingleTickerProviderStateMixin {
  List<Expense> _expenses = [];
  bool _loading = true;
  String _searchQuery = '';
  late AnimationController _animCtrl;
  final _sync = SyncService();

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _sync.addListener(_onSyncChange);
    _loadExpenses();
    // Refresh pending count
    final uid = AuthService().userId?.toString() ?? '';
    if (uid.isNotEmpty) _sync.refreshPending(uid);
  }

  void _onSyncChange() {
    if (mounted) setState(() {});
    // Jika sync selesai, refresh list
    if (_sync.status == SyncStatus.done) _loadExpenses();
  }

  @override
  void dispose() {
    _sync.removeListener(_onSyncChange);
    _animCtrl.dispose();
    super.dispose();
  }

  // ── 1. GET: Ambil semua expense ─────────────────────────
  Future<void> _loadExpenses() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getExpenses();
      if (!mounted) return;
      setState(() {
        _expenses = data;
        _loading = false;
      });
      _animCtrl.forward(from: 0);
    } on TokenExpiredException catch (e) {
      // Token expired → AuthService sudah clear session, UI akan pindah ke Login
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppTheme.warning,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on ApiException catch (e) {
      _showError(e.message);
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      _showError('Tidak dapat terhubung ke server. Pastikan XAMPP menyala.');
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Manual Sync ──────────────────────────────────────────
  Future<void> _manualSync() async {
    final uid = AuthService().userId?.toString() ?? '';
    if (uid.isEmpty) return;
    await _sync.syncPending(userId: uid);
    if (_sync.lastError.isNotEmpty && mounted) {
      _showError('Sync gagal: ${_sync.lastError}');
    } else if (_sync.status == SyncStatus.done && mounted) {
      _showSuccess('Sync berhasil!');
    }
  }

  // ── 3. DELETE ───────────────────────────────────────────
  Future<void> _deleteExpense(Expense e) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Pengeluaran'),
        content: Text('Hapus "${e.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ApiService.deleteExpense(e.id!);
      _showSuccess('"${e.title}" berhasil dihapus');
      _loadExpenses();
    } on TokenExpiredException catch (ex) {
      _showError(ex.message);
    } on ApiException catch (ex) {
      _showError(ex.message);
    } catch (_) {
      _showError('Gagal menghapus. Periksa koneksi server.');
    }
  }

  // ── Snackbar helpers ────────────────────────────────────
  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(msg)),
        ]),
        backgroundColor: AppTheme.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'Coba Lagi',
          textColor: Colors.white,
          onPressed: _loadExpenses,
        ),
      ),
    );
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(msg),
        ]),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Filtered list ───────────────────────────────────────
  List<Expense> get _filtered {
    if (_searchQuery.isEmpty) return _expenses;
    final q = _searchQuery.toLowerCase();
    return _expenses
        .where((e) =>
            e.title.toLowerCase().contains(q) ||
            e.categoryName.toLowerCase().contains(q))
        .toList();
  }

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  /// Parse tanggal dari MySQL (format: 'yyyy-MM-dd') sebagai LOCAL date
  /// Menghindari bug timezone UTC yang bisa geser 1 hari
  DateTime _parseDate(String dateStr) {
    try {
      final parts = dateStr.split('-');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[0]), // year
          int.parse(parts[1]), // month
          int.parse(parts[2]), // day
        );
      }
    } catch (_) {}
    return DateTime.now();
  }

  // ── 2. POST: Bottom Sheet Form ──────────────────────────
  void _showAddForm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddExpenseSheet(
        settings: widget.settings,
        onSaved: () {
          Navigator.pop(context);
          _loadExpenses();
          _showSuccess('Expense berhasil ditambahkan!');
        },
        onError: _showError,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.settings.isDarkMode;
    final expenses = _filtered;
    final total = expenses.fold(0.0, (s, e) => s + e.amount);

    final pendingCount = _sync.pendingCount;
    final syncStatus   = _sync.status;

    return Scaffold(
      appBar: AppBar(
        title: const Text('API Expenses'),
        actions: [
          // ── Manual Sync Button dengan badge pending ──────
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: syncStatus == SyncStatus.syncing
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.sync_rounded),
                tooltip: 'Sync data pending ke server',
                onPressed: syncStatus == SyncStatus.syncing ? null : _manualSync,
              ),
              if (pendingCount > 0)
                Positioned(
                  right: 6, top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: AppTheme.warning,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$pendingCount',
                      style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh dari server',
            onPressed: _loadExpenses,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Cari pengeluaran...',
                hintStyle: const TextStyle(color: Colors.white54),
                prefixIcon: const Icon(Icons.search, color: Colors.white54),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white54),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withAlpha(20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
      ),

      // ── Body ──────────────────────────────────────────
      body: Column(
        children: [
          // ── Sync Status Banner ───────────────────────────
          if (pendingCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.warning.withAlpha(30),
              child: Row(children: [
                const Icon(Icons.cloud_off_rounded, size: 14, color: AppTheme.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$pendingCount item menunggu sinkronisasi',
                    style: const TextStyle(fontSize: 12, color: AppTheme.warning, fontWeight: FontWeight.w600),
                  ),
                ),
                GestureDetector(
                  onTap: _manualSync,
                  child: const Text('Sync Sekarang',
                    style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.bold)),
                ),
              ]),
            ),

          // Summary banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: isDark ? AppTheme.darkSurface : Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const Icon(Icons.cloud_done_rounded,
                      size: 14, color: AppTheme.success),
                  const SizedBox(width: 4),
                  Text('${expenses.length} transaksi dari API',
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              isDark ? Colors.white54 : Colors.black45)),
                ]),
                Text(
                  'Total: ${widget.settings.formatAmount(total)}',
                  style: const TextStyle(
                      color: AppTheme.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // 4. Loading / List / Empty
          Expanded(
            child: _loading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Mengambil data dari server...'),
                      ],
                    ),
                  )
                : expenses.isEmpty
                    ? _emptyState()
                    : RefreshIndicator(
                        onRefresh: _loadExpenses,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: expenses.length,
                          itemBuilder: (_, i) {
                            final e = expenses[i];
                            return _buildCard(e, isDark, i);
                          },
                        ),
                      ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'api_exp_fab',
        onPressed: _showAddForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }

  // ── Expense Card ──────────────────────────────────────
  Widget _buildCard(Expense e, bool isDark, int index) {
    final catColor = _hexColor(e.categoryColor);
    // Gunakan _parseDate agar tidak ada timezone shift UTC vs lokal
    final dateStr = DateFormat('d MMM yyyy').format(_parseDate(e.date));

    return Dismissible(
      key: Key('api_exp_${e.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppTheme.danger,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_rounded, color: Colors.white, size: 28),
            SizedBox(height: 4),
            Text('Hapus', style: TextStyle(color: Colors.white, fontSize: 11)),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        await _deleteExpense(e);
        return false; // we handle reload ourselves
      },
      child: AnimatedBuilder(
        animation: _animCtrl,
        builder: (_, child) {
          final delay = (index * 0.07).clamp(0.0, 0.9);
          final t = (((_animCtrl.value - delay) / (1.0 - delay)).clamp(0.0, 1.0));
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 24 * (1 - t)),
              child: child,
            ),
          );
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
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Category icon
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
                // Info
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
                      // Tags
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
                                        color: _hexColor(t.color)
                                            .withAlpha(30),
                                        borderRadius:
                                            BorderRadius.circular(4),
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
                      // Note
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
                // Amount
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      widget.settings.formatAmount(e.amount),
                      style: const TextStyle(
                          color: AppTheme.danger,
                          fontWeight: FontWeight.bold,
                          fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () => _deleteExpense(e),
                      child: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── 6. Empty State ─────────────────────────────────────
  Widget _emptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: AppTheme.primary.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.receipt_long_rounded,
                  size: 44, color: AppTheme.primary),
            ),
            const SizedBox(height: 16),
            const Text('Belum ada pengeluaran',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Tidak ada hasil untuk "$_searchQuery"'
                  : 'Tekan tombol + untuk menambah expense baru',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 24),
            if (_searchQuery.isEmpty)
              ElevatedButton.icon(
                onPressed: _showAddForm,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Pertama'),
              ),
          ],
        ),
      );
}

// ============================================================
//  _AddExpenseSheet  –  Bottom sheet form untuk POST expense
// ============================================================
class _AddExpenseSheet extends StatefulWidget {
  final AppSettings settings;
  final VoidCallback onSaved;
  final void Function(String) onError;

  const _AddExpenseSheet({
    required this.settings,
    required this.onSaved,
    required this.onError,
  });

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<Category> _categories = [];
  List<Tag> _allTags = [];
  Set<int> _selectedTagIds = {};
  int? _selectedCategoryId;
  DateTime _selectedDate = DateTime.now();
  bool _loadingData = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFormData() async {
    try {
      final catsFuture = ApiService.getCategories();
      final tagsFuture = ApiService.getTags();
      
      final results = await Future.wait([catsFuture, tagsFuture]);
      
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<Category>;
        _selectedCategoryId = _categories.isNotEmpty ? _categories.first.id : null;
        _allTags = results[1] as List<Tag>;
        _loadingData = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingData = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Color _hexColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      widget.onError('Pilih kategori terlebih dahulu');
      return;
    }
    setState(() => _saving = true);

    try {
      final expense = Expense(
        title: _titleCtrl.text.trim(),
        amount: double.parse(_amountCtrl.text.replaceAll(',', '')),
        categoryId: _selectedCategoryId!,
        date: DateFormat('yyyy-MM-dd').format(_selectedDate),
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );
      await ApiService.addExpense(expense, _selectedTagIds.toList());
      widget.onSaved();
    } on ApiException catch (e) {
      widget.onError(e.message);
      if (mounted) setState(() => _saving = false);
    } catch (_) {
      widget.onError('Gagal menambah. Periksa koneksi server.');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.settings.isDarkMode;
    final bg = isDark ? AppTheme.darkCard : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Row(
                children: [
                  const Icon(Icons.add_circle_outline, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  const Text('Tambah Expense Baru',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withAlpha(25),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(children: [
                      Icon(Icons.cloud_rounded,
                          size: 12, color: AppTheme.success),
                      SizedBox(width: 3),
                      Text('via API',
                          style: TextStyle(
                              fontSize: 10, color: AppTheme.success)),
                    ]),
                  ),
                ],
              ),
              const Divider(height: 24),

              // ── Judul ─────────────────────────────────────
              _label('Judul Pengeluaran *'),
              TextFormField(
                controller: _titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Mis: Makan siang',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // ── Jumlah ────────────────────────────────────
              _label('Jumlah (${widget.settings.currency}) *'),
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
              const SizedBox(height: 14),

              // ── Kategori ──────────────────────────────────
              _label('Kategori *'),
              _loadingData
                  ? const Center(child: CircularProgressIndicator())
                  : _categories.isEmpty
                      ? const Text('Tidak ada kategori di server',
                          style: TextStyle(color: AppTheme.warning))
                      : DropdownButtonFormField<int>(
                          value: _selectedCategoryId,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor:
                                isDark ? AppTheme.darkCard : Colors.white,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: isDark
                                        ? AppTheme.darkBorder
                                        : const Color(0xFFDDE1E7))),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: isDark
                                        ? AppTheme.darkBorder
                                        : const Color(0xFFDDE1E7))),
                          ),
                          dropdownColor:
                              isDark ? AppTheme.darkCard : Colors.white,
                          items: _categories
                              .map((c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Row(children: [
                                      Text(c.icon,
                                          style: const TextStyle(
                                              fontSize: 20)),
                                      const SizedBox(width: 10),
                                      Text(c.name),
                                    ]),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedCategoryId = v),
                        ),
              const SizedBox(height: 14),

              // ── Tanggal ───────────────────────────────────
              _label('Tanggal'),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isDark
                            ? AppTheme.darkBorder
                            : const Color(0xFFDDE1E7)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 18, color: AppTheme.primary),
                    const SizedBox(width: 10),
                    Text(
                      DateFormat('EEEE, d MMMM yyyy')
                          .format(_selectedDate),
                      style: TextStyle(
                          color:
                              isDark ? Colors.white70 : Colors.black87),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 14),

              // ── Tags (pilih beberapa) ───────────────────
              _label('Tags (pilih beberapa)'),
              _loadingData
                  ? const Center(child: CircularProgressIndicator())
                  : _allTags.isEmpty
                      ? const Text('Belum ada tag di server',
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
              const SizedBox(height: 14),

              // ── Catatan ───────────────────────────────────
              _label('Catatan (opsional)'),
              TextFormField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Tambahkan catatan...',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 24),

              // ── Submit Button ─────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    _saving ? 'Menyimpan ke API...' : 'Simpan ke API',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ),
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
