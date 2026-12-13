import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Pusat pengelolaan database lokal SQLite untuk seluruh modul MyTimo
/// sesuai Data Requirements (Section 2.5) dan Notification (Section 2.9) PRD REVISI NEW.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _databaseName = 'mytimo_local.db';
  static const int _databaseVersion = 3;
  static const String demoUserId = 'usr_demo_default';

  Database? _database;

  /// Mengambil instance database (lazy singleton).
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _databaseName);

    return openDatabase(
      fullPath,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      const tables = [
        'plants',
        'scan_history',
        'diagnoses',
        'treatment_plans',
        'monitoring_records',
      ];
      for (final table in tables) {
        try {
          await db.execute(
            "ALTER TABLE $table ADD COLUMN user_id TEXT NOT NULL DEFAULT '$demoUserId'",
          );
        } catch (_) {}
      }
    }
    if (oldVersion < 3) {
      try {
        await db.execute(
          "ALTER TABLE diagnoses ADD COLUMN notes TEXT NOT NULL DEFAULT ''",
        );
      } catch (_) {}
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_meta (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Tabel Users (Akun & Profil Pengguna)
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        farm_location TEXT NOT NULL DEFAULT '',
        avatar_path TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 2. Tabel Plants (Modul 1: Data Tanaman - penghubung seluruh aktivitas)
    await db.execute('''
      CREATE TABLE plants (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '$demoUserId',
        name TEXT NOT NULL,
        variety TEXT NOT NULL DEFAULT '',
        hst INTEGER NOT NULL DEFAULT 1,
        location TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Belum Dipindai',
        badge_text TEXT NOT NULL DEFAULT 'Belum Scan',
        image_path TEXT NOT NULL DEFAULT '',
        is_new INTEGER NOT NULL DEFAULT 0,
        planting_date TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 3. Tabel Scan History (Modul 1: Riwayat Pemindaian & Citra Tanaman)
    await db.execute('''
      CREATE TABLE scan_history (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '$demoUserId',
        plant_id TEXT NOT NULL,
        plant_name TEXT NOT NULL,
        title TEXT NOT NULL,
        disease_name TEXT NOT NULL,
        confidence REAL NOT NULL,
        status TEXT NOT NULL,
        image_asset TEXT NOT NULL,
        input_source TEXT NOT NULL DEFAULT 'camera',
        process_status TEXT NOT NULL DEFAULT 'completed',
        notes TEXT NOT NULL DEFAULT '',
        scanned_at TEXT NOT NULL,
        FOREIGN KEY (plant_id) REFERENCES plants (id) ON DELETE CASCADE
      )
    ''');

    // 4. Tabel Diagnoses (Modul 2: Hasil Diagnosis AI On-Device)
    await db.execute('''
      CREATE TABLE diagnoses (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '$demoUserId',
        scan_id TEXT NOT NULL,
        plant_id TEXT NOT NULL,
        disease_name TEXT NOT NULL,
        confidence REAL NOT NULL,
        validation_status TEXT NOT NULL DEFAULT 'valid',
        notes TEXT NOT NULL DEFAULT '',
        diagnosed_at TEXT NOT NULL,
        FOREIGN KEY (scan_id) REFERENCES scan_history (id) ON DELETE CASCADE,
        FOREIGN KEY (plant_id) REFERENCES plants (id) ON DELETE CASCADE
      )
    ''');

    // 5. Tabel Diseases (Data Referensi Penyakit Tomat)
    await db.execute('''
      CREATE TABLE diseases (
        id TEXT PRIMARY KEY,
        local_name TEXT NOT NULL,
        scientific_name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        treatment_steps TEXT NOT NULL,
        prevention_steps TEXT NOT NULL,
        image_path TEXT NOT NULL
      )
    ''');

    // 6. Tabel Treatment Plans (Modul 3: Rencana Penanganan)
    await db.execute('''
      CREATE TABLE treatment_plans (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '$demoUserId',
        plant_id TEXT,
        plant_name TEXT NOT NULL,
        disease_name TEXT NOT NULL,
        diagnosis_id TEXT,
        status TEXT NOT NULL,
        priority TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        target_date TEXT NOT NULL,
        FOREIGN KEY (plant_id) REFERENCES plants (id) ON DELETE SET NULL
      )
    ''');

    // 7. Tabel Treatment Steps (Modul 3: Langkah & Progres Tindakan)
    await db.execute('''
      CREATE TABLE treatment_steps (
        id TEXT PRIMARY KEY,
        plan_id TEXT NOT NULL,
        description TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        step_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (plan_id) REFERENCES treatment_plans (id) ON DELETE CASCADE
      )
    ''');

    // 8. Tabel Monitoring Records (Modul 4: Data Monitoring & Analisis)
    await db.execute('''
      CREATE TABLE monitoring_records (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '$demoUserId',
        plant_id TEXT NOT NULL,
        scan_id TEXT,
        record_date TEXT NOT NULL,
        condition TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        progress_status TEXT NOT NULL,
        next_check_at TEXT,
        FOREIGN KEY (plant_id) REFERENCES plants (id) ON DELETE CASCADE
      )
    ''');

    // 9. Tabel Notifications (Section 2.9: Penyimpanan & Status Notifikasi Lokal)
    await db.execute('''
      CREATE TABLE notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        module TEXT NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        payload TEXT NOT NULL DEFAULT '',
        plant_id TEXT,
        target_route TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'scheduled',
        scheduled_at TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 10. Tabel Metadata Aplikasi (Flag seed satu kali agar data bawaan yang dihapus tidak dibuat ulang)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<String?> getMeta(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ===========================================================================
  // Helper CRUD Umum untuk Seluruh Modul
  // ===========================================================================

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return db.insert(
      table,
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> insertIgnore(String table, Map<String, dynamic> data) async {
    final db = await database;
    return db.insert(
      table,
      data,
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<Map<String, dynamic>>> queryAll(
    String table, {
    String? orderBy,
  }) async {
    final db = await database;
    return db.query(table, orderBy: orderBy);
  }

  Future<List<Map<String, dynamic>>> queryWhere(
    String table, {
    required String where,
    required List<Object?> whereArgs,
    String? orderBy,
  }) async {
    final db = await database;
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
    );
  }

  Future<int> updateById(
    String table,
    String id,
    Map<String, dynamic> data, {
    String idColumn = 'id',
  }) async {
    final db = await database;
    return db.update(
      table,
      data,
      where: '$idColumn = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateWhere(
    String table,
    Map<String, dynamic> data, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final db = await database;
    return db.update(
      table,
      data,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> deleteWhere(
    String table, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final db = await database;
    return db.delete(
      table,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> deleteById(
    String table,
    String id, {
    String idColumn = 'id',
  }) async {
    final db = await database;
    return db.delete(
      table,
      where: '$idColumn = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
