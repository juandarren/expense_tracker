import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../app_theme.dart';
import '../services/api_service.dart';

class LoginScreen extends StatefulWidget {
  final AppSettings settings;
  const LoginScreen({super.key, required this.settings});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey          = GlobalKey<FormState>();
  final _emailCtrl        = TextEditingController();
  final _passwordCtrl     = TextEditingController();
  final _confirmPassCtrl  = TextEditingController();
  final _nameCtrl         = TextEditingController();

  bool _isLoginMode             = true;
  bool _obscurePassword         = true;
  bool _obscureConfirmPassword  = true;
  bool _isLoading               = false;
  String _loadingMsg            = '';

  final _auth = AuthService();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPassCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: Colors.white,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
          ),
        ]),
        backgroundColor: isError ? AppTheme.danger : AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final email    = _emailCtrl.text.trim().toLowerCase();
    final password = _passwordCtrl.text;

    setState(() {
      _isLoading  = true;
      _loadingMsg = _isLoginMode ? 'Sedang masuk...' : 'Membuat akun...';
    });

    try {
      if (_isLoginMode) {
        await _auth.login(email, password);
        // AppSettings will reactively switch to MainNavigator
        widget.settings.notifyLogin(_auth.currentUser!.email, _auth.userId!);
      } else {
        final name = _nameCtrl.text.trim();
        await _auth.register(email, password, name: name);
        widget.settings.notifyLogin(_auth.currentUser!.email, _auth.userId!);
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Gagal terhubung ke server. Periksa koneksi Anda.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _googleSignIn() async {
    // Google Sign-In tidak didukung di platform Windows desktop
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux   ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      _snack('Google Sign-In hanya tersedia di Android / iOS.', isError: false);
      return;
    }
    _snack('Google Sign-In: tambahkan google_sign_in package & konfigurasi Firebase.', isError: false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark      = widget.settings.isDarkMode;
    final primary     = AppTheme.primary;
    final cardBg      = isDark ? AppTheme.darkSurface : Colors.white;
    final textTheme   = Theme.of(context).textTheme;
    final labelStyle  = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: isDark ? Colors.white70 : Colors.black87,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Header ──────────────────────────────────
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [primary, primary.withAlpha(180)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withAlpha(80),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Expense Tracker',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kelola pengeluaran harian Anda dengan mudah',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 32),

                // ── Form Card ────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? Colors.black45 : Colors.black12,
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      )
                    ],
                    border: Border.all(
                      color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Tabs ──────────────────────────────
                        Row(
                          children: [
                            _tab('Masuk',  _isLoginMode,  () => _switchMode(true)),
                            _tab('Daftar', !_isLoginMode, () => _switchMode(false)),
                          ],
                        ),
                        const SizedBox(height: 28),

                        // ── Name (Register only) ──────────────
                        if (!_isLoginMode) ...[
                          Text('Nama', style: labelStyle),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _nameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: _inputDeco('Nama lengkap', Icons.person_outline_rounded, isDark),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // ── Email ─────────────────────────────
                        Text('Email', style: labelStyle),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: _inputDeco('nama@domain.com', Icons.email_outlined, isDark),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Email wajib diisi';
                            if (!RegExp(r'^[\w\-.]+@[\w\-.]+\.\w{2,}$').hasMatch(v)) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),

                        // ── Password ──────────────────────────
                        Text('Password', style: labelStyle),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          decoration: _inputDeco('••••••', Icons.lock_outlined, isDark,
                            suffix: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                size: 20,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Password wajib diisi';
                            if (v.length < 6) return 'Password minimal 6 karakter';
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),

                        // ── Confirm Password (Register only) ──
                        if (!_isLoginMode) ...[
                          Text('Konfirmasi Password', style: labelStyle),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _confirmPassCtrl,
                            obscureText: _obscureConfirmPassword,
                            decoration: _inputDeco('••••••', Icons.lock_outlined, isDark,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 20,
                                ),
                                onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Konfirmasi password wajib diisi';
                              if (v != _passwordCtrl.text) return 'Password tidak cocok';
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                        ] else
                          const SizedBox(height: 8),

                        // ── Submit Button ─────────────────────
                        ElevatedButton(
                          onPressed: _isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _isLoading
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(
                                      width: 18, height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(_loadingMsg, style: const TextStyle(color: Colors.white)),
                                  ],
                                )
                              : Text(
                                  _isLoginMode ? 'Masuk' : 'Daftar Sekarang',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                        ),

                        const SizedBox(height: 16),

                        // ── Divider OR ────────────────────────
                        Row(children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text('atau', style: TextStyle(color: isDark ? Colors.white38 : Colors.black38)),
                          ),
                          const Expanded(child: Divider()),
                        ]),
                        const SizedBox(height: 16),

                        // ── Google Sign-In ────────────────────
                        OutlinedButton.icon(
                          onPressed: _isLoading ? null : _googleSignIn,
                          icon: Container(
                            width: 24, height: 24,
                            alignment: Alignment.center,
                            child: const Text('G', style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF4285F4),
                            )),
                          ),
                          label: const Text('Lanjutkan dengan Google'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            side: BorderSide(
                              color: isDark ? AppTheme.darkBorder : const Color(0xFFDDE1E7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                if (_isLoginMode)
                  Text(
                    'Akun Demo: admin@gmail.com / admin123',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white30 : Colors.black38,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Column(children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: active
                ? AppTheme.primary
                : (widget.settings.isDarkMode ? Colors.white38 : Colors.black38),
          ),
        ),
        const SizedBox(height: 6),
        Container(height: 3, color: active ? AppTheme.primary : Colors.transparent),
      ]),
    ),
  );

  InputDecoration _inputDeco(String hint, IconData icon, bool isDark, {Widget? suffix}) =>
    InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      filled: true,
      fillColor: isDark ? AppTheme.darkCard : const Color(0xFFF8FAFC),
    );

  void _switchMode(bool toLogin) {
    setState(() {
      _isLoginMode = toLogin;
      _formKey.currentState?.reset();
      _passwordCtrl.clear();
      _confirmPassCtrl.clear();
    });
  }
}
