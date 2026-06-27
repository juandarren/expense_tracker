import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'models/category_model.dart';
import 'models/tag_model.dart';
import 'models/expense_model.dart';

/// DatabaseHelper - Singleton class managing all SQLite operations
/// Compatible with DB Browser for SQLite for visual inspection
/// v2: tambahan sync_status & user_id untuk offline-first
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  // Database config
  static const String _dbName    = 'expense_tracker.db';
  static const int    _dbVersion = 2; // upgrade ke versi 2

  // Table names
  static const String tableCategories = 'categories';
  static const String tableTags       = 'tags';
  static const String tableExpenses   = 'expenses';
  static const String tableExpenseTags = 'expense_tags';

  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path   = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Creates all tables (fresh install)
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableCategories (
        id    INTEGER PRIMARY KEY AUTOINCREMENT,
        name  TEXT NOT NULL,
        icon  TEXT NOT NULL DEFAULT '📁',
        color TEXT NOT NULL DEFAULT '#6C63FF'
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableTags (
        id    INTEGER PRIMARY KEY AUTOINCREMENT,
        name  TEXT NOT NULL,
        color TEXT NOT NULL DEFAULT '#FF6B6B'
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableExpenses (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id      TEXT    NOT NULL DEFAULT '',
        server_id    INTEGER,
        title        TEXT    NOT NULL,
        amount       REAL    NOT NULL,
        category_id  INTEGER NOT NULL,
        date         TEXT    NOT NULL,
        note         TEXT,
        sync_status  TEXT    NOT NULL DEFAULT 'synced',
        created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
        FOREIGN KEY (category_id) REFERENCES $tableCategories(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableExpenseTags (
        expense_id INTEGER NOT NULL,
        tag_id     INTEGER NOT NULL,
        PRIMARY KEY (expense_id, tag_id),
        FOREIGN KEY (expense_id) REFERENCES $tableExpenses(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id)     REFERENCES $tableTags(id)     ON DELETE CASCADE
      )
    ''');

    await _seedDefaultData(db);
  }

  /// Upgrade dari v1 ke v2
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Tambah kolom baru ke expenses
      try {
        await db.execute("ALTER TABLE $tableExpenses ADD COLUMN user_id TEXT NOT NULL DEFAULT ''");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE $tableExpenses ADD COLUMN server_id INTEGER");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE $tableExpenses ADD COLUMN sync_status TEXT NOT NULL DEFAULT 'synced'");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE $tableExpenses ADD COLUMN created_at TEXT NOT NULL DEFAULT (datetime('now'))");
      } catch (_) {}
    }
  }

  Future<void> _seedDefaultData(Database db) async {
    final defaultCategories = [
      {'name': 'Makanan & Minuman', 'icon': '🍔', 'color': '#FF6B6B'},
      {'name': 'Transportasi',      'icon': '🚗', 'color': '#4ECDC4'},
      {'name': 'Belanja',           'icon': '🛍️', 'color': '#A29BFE'},
      {'name': 'Kesehatan',         'icon': '💊', 'color': '#00B894'},
      {'name': 'Hiburan',           'icon': '🎮', 'color': '#FDCB6E'},
      {'name': 'Pendidikan',        'icon': '📚', 'color': '#0984E3'},
      {'name': 'Lainnya',           'icon': '📦', 'color': '#636E72'},
    ];
    for (final cat in defaultCategories) {
      await db.insert(tableCategories, cat);
    }

    final defaultTags = [
      {'name': 'Penting',   'color': '#FF4757'},
      {'name': 'Rutin',     'color': '#2ED573'},
      {'name': 'Mendadak',  'color': '#FFA502'},
      {'name': 'Online',    'color': '#1E90FF'},
      {'name': 'Offline',   'color': '#A29BFE'},
    ];
    for (final tag in defaultTags) {
      await db.insert(tableTags, tag);
    }
  }

  // ─────────────────────────────────────────────
  // CATEGORY CRUD
  // ─────────────────────────────────────────────

  Future<int> insertCategory(Category category) async {
    final db = await database;
    return await db.insert(tableCategories, {
      'name':  category.name,
      'icon':  category.icon,
      'color': category.color,
    });
  }

  Future<List<Category>> getAllCategories() async {
    final db   = await database;
    final maps = await db.query(tableCategories, orderBy: 'name ASC');
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<int> updateCategory(Category category) async {
    final db = await database;
    return await db.update(
      tableCategories,
      {'name': category.name, 'icon': category.icon, 'color': category.color},
      where: 'id = ?', whereArgs: [category.id],
    );
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.delete(tableCategories, where: 'id = ?', whereArgs: [id]);
  }

  // ─────────────────────────────────────────────
  // TAG CRUD
  // ─────────────────────────────────────────────

  Future<int> insertTag(Tag tag) async {
    final db = await database;
    return await db.insert(tableTags, {'name': tag.name, 'color': tag.color});
  }

  Future<List<Tag>> getAllTags() async {
    final db   = await database;
    final maps = await db.query(tableTags, orderBy: 'name ASC');
    return maps.map((m) => Tag.fromMap(m)).toList();
  }

  Future<int> updateTag(Tag tag) async {
    final db = await database;
    return await db.update(
      tableTags,
      {'name': tag.name, 'color': tag.color},
      where: 'id = ?', whereArgs: [tag.id],
    );
  }

  Future<int> deleteTag(int id) async {
    final db = await database;
    return await db.delete(tableTags, where: 'id = ?', whereArgs: [id]);
  }

  // ─────────────────────────────────────────────
  // EXPENSE CRUD (local SQLite)
  // ─────────────────────────────────────────────

  Future<int> insertExpense(Expense expense, List<int> tagIds) async {
    final db = await database;
    final id = await db.insert(tableExpenses, {
      'title':       expense.title,
      'amount':      expense.amount,
      'category_id': expense.categoryId,
      'date':        expense.date,
      'note':        expense.note,
      'sync_status': 'synced',
    });
    for (final tagId in tagIds) {
      await db.insert(tableExpenseTags, {'expense_id': id, 'tag_id': tagId});
    }
    return id;
  }

  // ── Offline insert (sync_status = 'pending') ────────────
  Future<int> insertExpenseOffline(
    Expense expense,
    List<int> tagIds,
    String userId,
  ) async {
    final db = await database;
    final id = await db.insert(tableExpenses, {
      'user_id':     userId,
      'title':       expense.title,
      'amount':      expense.amount,
      'category_id': expense.categoryId,
      'date':        expense.date,
      'note':        expense.note,
      'sync_status': 'pending',
    });
    for (final tagId in tagIds) {
      await db.insert(tableExpenseTags, {'expense_id': id, 'tag_id': tagId});
    }
    return id;
  }

  // ── Ambil expense pending milik user ────────────────────
  Future<List<Expense>> getPendingExpenses(String userId) async {
    final db   = await database;
    final maps = await db.rawQuery('''
      SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.color AS category_color
      FROM $tableExpenses e
      INNER JOIN $tableCategories c ON e.category_id = c.id
      WHERE e.user_id = ? AND e.sync_status IN ('pending', 'failed')
      ORDER BY e.created_at ASC
    ''', [userId]);

    final expenses = maps.map((m) => Expense.fromMap(m)).toList();
    for (final exp in expenses) {
      exp.tags = await getTagsForExpense(exp.id!);
    }
    return expenses;
  }

  // ── Count pending ────────────────────────────────────────
  Future<int> countPendingExpenses(String userId) async {
    final db     = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as cnt FROM $tableExpenses WHERE user_id = ? AND sync_status IN ('pending', 'failed')",
      [userId],
    );
    return (result.first['cnt'] as int?) ?? 0;
  }

  // ── Mark synced (server_id di-update) ───────────────────
  Future<void> markExpenseSynced(int localId, int serverId) async {
    final db = await database;
    await db.update(
      tableExpenses,
      {'sync_status': 'synced', 'server_id': serverId},
      where: 'id = ?', whereArgs: [localId],
    );
  }

  // ── Mark failed ──────────────────────────────────────────
  Future<void> markExpenseFailed(int localId) async {
    final db = await database;
    await db.update(
      tableExpenses,
      {'sync_status': 'failed'},
      where: 'id = ?', whereArgs: [localId],
    );
  }

  Future<List<Expense>> getAllExpenses({int? filterTagId}) async {
    final db = await database;

    String query = '''
      SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.color AS category_color
      FROM $tableExpenses e
      INNER JOIN $tableCategories c ON e.category_id = c.id
    ''';

    List<dynamic> args = [];

    if (filterTagId != null) {
      query += '''
        INNER JOIN $tableExpenseTags et ON e.id = et.expense_id
        WHERE et.tag_id = ?
      ''';
      args.add(filterTagId);
    }

    query += ' ORDER BY e.date DESC, e.id DESC';

    final maps     = await db.rawQuery(query, args.isEmpty ? null : args);
    final expenses = maps.map((m) => Expense.fromMap(m)).toList();

    for (final expense in expenses) {
      expense.tags = await getTagsForExpense(expense.id!);
    }
    return expenses;
  }

  Future<List<Tag>> getTagsForExpense(int expenseId) async {
    final db   = await database;
    final maps = await db.rawQuery('''
      SELECT t.* FROM $tableTags t
      INNER JOIN $tableExpenseTags et ON t.id = et.tag_id
      WHERE et.expense_id = ?
      ORDER BY t.name ASC
    ''', [expenseId]);
    return maps.map((m) => Tag.fromMap(m)).toList();
  }

  Future<int> updateExpense(Expense expense, List<int> tagIds) async {
    final db = await database;
    await db.update(
      tableExpenses,
      {
        'title':       expense.title,
        'amount':      expense.amount,
        'category_id': expense.categoryId,
        'date':        expense.date,
        'note':        expense.note,
      },
      where: 'id = ?', whereArgs: [expense.id],
    );
    await db.delete(tableExpenseTags, where: 'expense_id = ?', whereArgs: [expense.id]);
    for (final tagId in tagIds) {
      await db.insert(tableExpenseTags, {'expense_id': expense.id, 'tag_id': tagId});
    }
    return expense.id!;
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete(tableExpenses, where: 'id = ?', whereArgs: [id]);
  }

  // ─────────────────────────────────────────────
  // STATISTICS
  // ─────────────────────────────────────────────

  Future<double> getTotalExpenseByMonth(String yearMonth) async {
    final db     = await database;
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM $tableExpenses WHERE date LIKE ?',
      ['$yearMonth%'],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalExpense() async {
    final db     = await database;
    final result = await db.rawQuery('SELECT SUM(amount) as total FROM $tableExpenses');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }
}
