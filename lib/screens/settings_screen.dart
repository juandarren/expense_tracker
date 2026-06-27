import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/api_service.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  const SettingsScreen({super.key, required this.settings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final List<String> _currencies = [
    'IDR', 'USD', 'EUR', 'SGD', 'MYR', 'JPY', 'GBP', 'AUD',
  ];

  late TextEditingController _budgetCtrl;

  @override
  void initState() {
    super.initState();
    _budgetCtrl = TextEditingController(
      text: widget.settings.monthlyBudget.toStringAsFixed(0),
    );
    widget.settings.addListener(_onSettingsChange);
  }

  void _onSettingsChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _budgetCtrl.dispose();
    widget.settings.removeListener(_onSettingsChange);
    super.dispose();
  }

  void _saveBudget() {
    final val = double.tryParse(_budgetCtrl.text.replaceAll(',', ''));
    if (val != null && val > 0) {
      widget.settings.setMonthlyBudget(val);
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Budget berhasil disimpan'),
          backgroundColor: AppTheme.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Masukkan nilai budget yang valid'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.settings.isDarkMode;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Session Section ─────────────────────────────
          _sectionHeader('👤 Akun'),
          _settingsCard([
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.person_rounded, color: AppTheme.primary),
              ),
              title: const Text('Masuk sebagai',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(widget.settings.userEmail.isNotEmpty
                  ? widget.settings.userEmail
                  : 'admin@gmail.com'),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.danger.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.logout_rounded, color: AppTheme.danger),
              ),
              title: const Text('Keluar dari Akun',
                  style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.danger)),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Keluar'),
                    content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Batal'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          // Logout aman: invalidasi token di server terlebih dahulu
                          await AuthService().logout();
                          widget.settings.notifyLogout();
                        },
                        child: const Text('Keluar', style: TextStyle(color: AppTheme.danger)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ]),

          const SizedBox(height: 16),

          // ── Appearance Section ──────────────────────────
          _sectionHeader('🎨 Tampilan'),
          _settingsCard([
            SwitchListTile(
              title: const Text('Dark Mode',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(isDark ? 'Mode gelap aktif' : 'Mode terang aktif'),
              value: isDark,
              onChanged: (v) => widget.settings.setDarkMode(v),
              secondary: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.primary.withAlpha(30)
                      : Colors.amber.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: isDark ? AppTheme.primary : Colors.amber,
                ),
              ),
              activeThumbColor: AppTheme.primary,
              activeTrackColor: AppTheme.primaryLight,
            ),
          ]),

          const SizedBox(height: 16),

          // ── Currency Section ─────────────────────────────
          _sectionHeader('💱 Mata Uang'),
          _settingsCard([
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pilih Mata Uang',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _currencies.map((cur) {
                      final isSelected = cur == widget.settings.currency;
                      return GestureDetector(
                        onTap: () => widget.settings.setCurrency(cur),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primary
                                : (isDark
                                    ? AppTheme.darkBorder
                                    : const Color(0xFFF0F0F5)),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppTheme.primary.withAlpha(80),
                                      blurRadius: 8,
                                    )
                                  ]
                                : null,
                          ),
                          child: Text(
                            cur,
                            style: TextStyle(
                              color: isSelected ? Colors.white : null,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ]),

          const SizedBox(height: 16),

          // ── Budget Section ────────────────────────────────
          _sectionHeader('💰 Budget Bulanan'),
          _settingsCard([
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budget saat ini: ${widget.settings.formatAmount(widget.settings.monthlyBudget)}',
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black45),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _budgetCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Budget (${widget.settings.currency})',
                            prefixIcon: const Icon(Icons.wallet_rounded),
                          ),
                          onSubmitted: (_) => _saveBudget(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: _saveBudget,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                        ),
                        child: const Text('Simpan'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ]),

          const SizedBox(height: 16),

          // ── About Section ─────────────────────────────────
          _sectionHeader('ℹ️ Tentang Aplikasi'),
          _settingsCard([
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.info_rounded, color: AppTheme.primary),
              ),
              title: const Text('Expense Tracker',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Versi 1.0.0'),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.success.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.storage_rounded,
                    color: AppTheme.success),
              ),
              title: const Text('Database',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('SQLite · Compatible dengan DB Browser'),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.code_rounded, color: AppTheme.accent),
              ),
              title: const Text('Framework',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Flutter · Dart'),
            ),
          ]),

          const SizedBox(height: 24),

          // DB Browser tip
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primary.withAlpha(30),
                  AppTheme.accent.withAlpha(20),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primary.withAlpha(60)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💡', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DB Browser Tips',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text(
                        'File database: expense_tracker.db\n'
                        'Lokasi (Android): /data/data/com.example.meet_3/databases/\n'
                        'Lokasi (Desktop): folder getDatabasesPath()',
                        style: TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary)),
      );

  Widget _settingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(children: children),
      ),
    );
  }
}
