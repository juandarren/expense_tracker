import 'dart:convert';
import 'package:flutter/foundation.dart' hide Category;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense_model.dart';
import '../models/category_model.dart';
import '../models/tag_model.dart';

// ============================================================
//  AuthService  –  Manajemen token & sesi pengguna
// ============================================================

class AuthUser {
  final int id;
  final String email;
  final String name;
  final String token;

  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.token,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json, String token) {
    return AuthUser(
      id:    (json['id'] as num).toInt(),
      email: json['email'] as String,
      name:  json['name']  as String? ?? '',
      token: token,
    );
  }
}

class AuthService extends ChangeNotifier {
  static const _keyToken     = 'auth_token';
  static const _keyUserId    = 'auth_user_id';
  static const _keyUserEmail = 'auth_user_email';
  static const _keyUserName  = 'auth_user_name';

  AuthUser? _currentUser;

  AuthUser? get currentUser => _currentUser;
  bool      get isLoggedIn  => _currentUser != null;
  String?   get token       => _currentUser?.token;
  int?      get userId      => _currentUser?.id;
  String    get userEmail   => _currentUser?.email ?? '';

  // ── Singleton ───────────────────────────────────────────
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // ── Load session tersimpan ───────────────────────────────
  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_keyToken);
    if (token == null) return;

    final id    = prefs.getInt(_keyUserId);
    final email = prefs.getString(_keyUserEmail) ?? '';
    final name  = prefs.getString(_keyUserName)  ?? '';
    if (id == null) return;

    _currentUser = AuthUser(id: id, email: email, name: name, token: token);
    notifyListeners();
  }

  // ── Simpan sesi setelah login ────────────────────────────
  Future<void> _saveSession(AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken,     user.token);
    await prefs.setInt   (_keyUserId,    user.id);
    await prefs.setString(_keyUserEmail, user.email);
    await prefs.setString(_keyUserName,  user.name);
    _currentUser = user;
    notifyListeners();
  }

  // ── Hapus sesi (logout) ──────────────────────────────────
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserName);
    _currentUser = null;
    notifyListeners();
  }

  // ── LOGIN via API ────────────────────────────────────────
  Future<AuthUser> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/auth.php?action=login'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: json.encode({'email': email, 'password': password}),
    ).timeout(const Duration(seconds: 15));

    final body = json.decode(response.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(body['message'] ?? 'Login gagal');
    }

    final user = AuthUser.fromJson(
      body['user'] as Map<String, dynamic>,
      body['token'] as String,
    );
    await _saveSession(user);
    return user;
  }

  // ── REGISTER via API ─────────────────────────────────────
  Future<AuthUser> register(String email, String password, {String name = ''}) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/auth.php?action=register'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: json.encode({'email': email, 'password': password, 'name': name.isEmpty ? email : name}),
    ).timeout(const Duration(seconds: 15));

    final body = json.decode(response.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(body['message'] ?? 'Registrasi gagal');
    }

    final user = AuthUser.fromJson(
      body['user'] as Map<String, dynamic>,
      body['token'] as String,
    );
    await _saveSession(user);
    return user;
  }

  // ── LOGOUT via API ───────────────────────────────────────
  Future<void> logout() async {
    if (_currentUser != null) {
      try {
        await http.post(
          Uri.parse('${ApiService.baseUrl}/auth.php?action=logout'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${_currentUser!.token}',
          },
        ).timeout(const Duration(seconds: 5));
      } catch (_) {
        // Lanjut logout lokal meski server tidak terjangkau
      }
    }
    await clearSession();
  }
}

// ============================================================
//  ApiService  –  HTTP client dengan Authorization header
// ============================================================

class ApiService {
  static const String baseUrl = 'http://localhost/meet_3_api/api';

  static const Duration _timeout = Duration(seconds: 15);

  // ── Buat header dengan token ─────────────────────────────
  static Map<String, String> _authHeaders({String? token}) {
    final t = token ?? AuthService().token;
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept':       'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
    };
  }

  // ── Cek status response & handle token expired ───────────
  static void _checkStatus(http.Response response) {
    if (response.statusCode == 401) {
      // Token expired → clear session
      AuthService().clearSession();
      final body = _tryDecode(response);
      throw TokenExpiredException(
        body?['message'] ?? 'Sesi Anda berakhir. Silakan login kembali.',
      );
    }
    if (response.statusCode >= 500) {
      throw ApiException('Server error (${response.statusCode})');
    }
    if (response.statusCode == 404) {
      throw ApiException('Endpoint tidak ditemukan (404)');
    }
  }

  static Map<String, dynamic>? _tryDecode(http.Response r) {
    try {
      return json.decode(r.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // ────────────────────────────────────────────────────────
  //  EXPENSES
  // ────────────────────────────────────────────────────────

  static Future<List<Expense>> getExpenses() async {
    final response = await http
        .get(Uri.parse('$baseUrl/expenses.php'), headers: _authHeaders())
        .timeout(_timeout);

    _checkStatus(response);

    final body = json.decode(response.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(body['message'] ?? 'Gagal mengambil data');
    }

    final list = body['data'] as List<dynamic>;
    return list.map((e) => Expense.fromApiMap(e as Map<String, dynamic>)).toList();
  }

  static Future<int> addExpense(Expense expense, List<int> tagIds) async {
    final payload = {
      'title':       expense.title,
      'amount':      expense.amount,
      'category_id': expense.categoryId,
      'date':        expense.date,
      'note':        expense.note ?? '',
      'tag_ids':     tagIds,
    };

    final response = await http
        .post(
          Uri.parse('$baseUrl/expenses.php'),
          headers: _authHeaders(),
          body: json.encode(payload),
        )
        .timeout(_timeout);

    _checkStatus(response);

    final body = json.decode(response.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(body['message'] ?? 'Gagal menambah expense');
    }
    return body['id'] as int;
  }

  static Future<void> deleteExpense(int id) async {
    final response = await http
        .delete(
          Uri.parse('$baseUrl/expenses.php?id=$id'),
          headers: _authHeaders(),
        )
        .timeout(_timeout);

    _checkStatus(response);

    final body = json.decode(response.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(body['message'] ?? 'Gagal menghapus expense');
    }
  }

  // ────────────────────────────────────────────────────────
  //  CATEGORIES & TAGS (tidak perlu auth khusus)
  // ────────────────────────────────────────────────────────

  static Future<List<Category>> getCategories() async {
    final response = await http
        .get(Uri.parse('$baseUrl/categories.php'), headers: _authHeaders())
        .timeout(_timeout);

    _checkStatus(response);

    final body = json.decode(response.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(body['message'] ?? 'Gagal mengambil kategori');
    }

    final list = body['data'] as List<dynamic>;
    return list.map((c) => Category.fromMap(c as Map<String, dynamic>)).toList();
  }

  static Future<List<Tag>> getTags() async {
    final response = await http
        .get(Uri.parse('$baseUrl/tags.php'), headers: _authHeaders())
        .timeout(_timeout);

    _checkStatus(response);

    final body = json.decode(response.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      throw ApiException(body['message'] ?? 'Gagal mengambil tag');
    }

    final list = body['data'] as List<dynamic>;
    return list.map((t) => Tag.fromMap(t as Map<String, dynamic>)).toList();
  }
}

// ── Custom Exceptions ────────────────────────────────────────
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => 'ApiException: $message';
}

class TokenExpiredException implements Exception {
  final String message;
  const TokenExpiredException(this.message);

  @override
  String toString() => 'TokenExpiredException: $message';
}
