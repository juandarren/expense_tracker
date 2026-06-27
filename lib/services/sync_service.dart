import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/expense_model.dart';
import 'api_service.dart';
import '../database_helper.dart';

// ============================================================
//  SyncService  –  Offline-first sync untuk expenses
//
//  Flow:
//    1. User tambah expense → disimpan lokal dg sync_status='pending'
//    2. SyncService mencoba upload ke server
//    3. Berhasil → sync_status='synced', server_id di-update
//    4. Gagal    → sync_status='failed' (retry manual)
// ============================================================

enum SyncStatus { idle, syncing, done, error }

class SyncService extends ChangeNotifier {
  // Singleton
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  SyncStatus _status        = SyncStatus.idle;
  int        _pendingCount  = 0;
  String     _lastError     = '';

  SyncStatus get status       => _status;
  int        get pendingCount => _pendingCount;
  String     get lastError    => _lastError;
  bool       get hasPending   => _pendingCount > 0;

  // ── Tambah expense secara offline ───────────────────────
  Future<int> insertOffline({
    required String userId,
    required Expense expense,
    required List<int> tagIds,
  }) async {
    final db   = DatabaseHelper();
    final id   = await db.insertExpenseOffline(expense, tagIds, userId);
    await _refreshPendingCount(userId);
    // Langsung coba sync jika ada koneksi
    unawaited(syncPending(userId: userId));
    return id;
  }

  // ── Sync semua pending records ke server ─────────────────
  Future<void> syncPending({required String userId}) async {
    if (_status == SyncStatus.syncing) return;

    _status = SyncStatus.syncing;
    _lastError = '';
    notifyListeners();

    try {
      final db      = DatabaseHelper();
      final pending = await db.getPendingExpenses(userId);

      for (final expense in pending) {
        try {
          final tagIds = expense.tags.map((t) => t.id!).toList();
          final serverId = await ApiService.addExpense(expense, tagIds);
          await db.markExpenseSynced(expense.id!, serverId);
        } on TokenExpiredException {
          // Token expired → stop sync, auth service sudah clear session
          _status   = SyncStatus.error;
          _lastError = 'Sesi berakhir. Silakan login kembali.';
          notifyListeners();
          return;
        } catch (e) {
          await db.markExpenseFailed(expense.id!);
          _lastError = e.toString();
        }
      }

      await _refreshPendingCount(userId);
      _status = SyncStatus.done;
    } catch (e) {
      _status    = SyncStatus.error;
      _lastError = e.toString();
    }

    notifyListeners();

    // Reset ke idle setelah 3 detik
    await Future.delayed(const Duration(seconds: 3));
    if (_status != SyncStatus.syncing) {
      _status = SyncStatus.idle;
      notifyListeners();
    }
  }

  Future<void> _refreshPendingCount(String userId) async {
    _pendingCount = await DatabaseHelper().countPendingExpenses(userId);
    notifyListeners();
  }

  Future<void> refreshPending(String userId) => _refreshPendingCount(userId);
}
