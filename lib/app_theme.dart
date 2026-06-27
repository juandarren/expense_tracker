import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  // ── Brand Colors ──────────────────────────────
  static const Color primary      = Color(0xFF6C63FF);
  static const Color primaryLight = Color(0xFF9C8FFF);
  static const Color accent       = Color(0xFF00D2FF);
  static const Color success      = Color(0xFF00B894);
  static const Color warning      = Color(0xFFFDCB6E);
  static const Color danger       = Color(0xFFFF6B6B);

  // ── Dark Theme Colors ─────────────────────────
  static const Color darkBg       = Color(0xFF0F0F1A);
  static const Color darkSurface  = Color(0xFF1A1A2E);
  static const Color darkCard     = Color(0xFF16213E);
  static const Color darkBorder   = Color(0xFF2D2D4E);

  // ── Light Theme Colors ────────────────────────
  static const Color lightBg      = Color(0xFFF5F6FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard    = Color(0xFFFFFFFF);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      colorScheme: const ColorScheme.dark(
        primary:   primary,
        secondary: accent,
        surface:   darkSurface,
        error:     danger,
      ),
      cardColor: darkCard,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: primary,
        unselectedItemColor: Colors.white38,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkCard,
        selectedColor: primary.withAlpha(80),
        labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dividerColor: darkBorder,
      useMaterial3: false,
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      colorScheme: const ColorScheme.light(
        primary:   primary,
        secondary: accent,
        surface:   lightSurface,
        error:     danger,
      ),
      cardColor: lightCard,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDDE1E7)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDDE1E7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: Colors.black38,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: lightBg,
        selectedColor: primary.withAlpha(40),
        labelStyle: const TextStyle(fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      useMaterial3: false,
    );
  }
}

// ── Settings Provider (simple approach with SharedPreferences) ────────────────
class AppSettings extends ChangeNotifier {
  static const _keyDarkMode = 'dark_mode';
  static const _keyCurrency = 'currency';
  static const _keyBudget   = 'monthly_budget';

  bool   _isLoggedIn    = false;
  String _userEmail     = '';
  int?   _userId;
  bool   _isDarkMode    = true;
  String _currency      = 'IDR';
  double _monthlyBudget = 3000000;

  bool   get isLoggedIn    => _isLoggedIn;
  String get userEmail      => _userEmail;
  int?   get userId        => _userId;
  bool   get isDarkMode    => _isDarkMode;
  String get currency      => _currency;
  double get monthlyBudget => _monthlyBudget;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn    = prefs.getBool('is_logged_in') ?? false;
    _userEmail     = prefs.getString('user_email') ?? '';
    _userId        = prefs.getInt('user_id');
    _isDarkMode    = prefs.getBool(_keyDarkMode) ?? true;
    _currency      = prefs.getString(_keyCurrency) ?? 'IDR';
    _monthlyBudget = prefs.getDouble(_keyBudget)  ?? 3000000;
    notifyListeners();
  }

  /// Dipanggil setelah login berhasil (dari LoginScreen / AuthService)
  void notifyLogin(String email, int userId) {
    _isLoggedIn = true;
    _userEmail  = email;
    _userId     = userId;
    notifyListeners();
  }

  /// Dipanggil setelah logout
  void notifyLogout() {
    _isLoggedIn = false;
    _userEmail  = '';
    _userId     = null;
    notifyListeners();
  }

  Future<void> login(String email) async {
    _isLoggedIn = true;
    _userEmail = email;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_email', email);
    notifyListeners();
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _userEmail = '';
    _userId    = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', false);
    await prefs.setString('user_email', '');
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDarkMode, value);
    notifyListeners();
  }

  Future<void> setCurrency(String value) async {
    _currency = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCurrency, value);
    notifyListeners();
  }

  Future<void> setMonthlyBudget(double value) async {
    _monthlyBudget = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyBudget, value);
    notifyListeners();
  }

  String formatAmount(double amount) {
    final formatted = amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '$_currency $formatted';
  }
}
