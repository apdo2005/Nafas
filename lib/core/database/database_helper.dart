import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/health_models.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'nafas.db';
  static const _dbVersion = 2;

  static const tableUserProfile = 'user_profile';
  static const tableAirQuality = 'air_quality_logs';
  static const tableSymptoms = 'symptom_logs';
  static const tableAppSettings = 'app_settings';

  /// التطبيق فيه مستخدم واحد، فبنثبت الـ id بتاعه.
  static const _profileId = 1;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableUserProfile (
        id             INTEGER PRIMARY KEY,
        condition_type TEXT NOT NULL,
        updated_at     TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableAirQuality (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        date        TEXT    NOT NULL,
        hour        INTEGER NOT NULL CHECK (hour BETWEEN 0 AND 23),
        aqi         INTEGER NOT NULL,
        pm25        REAL    NOT NULL,
        no2         REAL    NOT NULL,
        status_text TEXT    NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_air_date ON $tableAirQuality (date)');

    await db.execute('''
      CREATE TABLE $tableSymptoms (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        date          TEXT    NOT NULL UNIQUE,
        feeling_level INTEGER NOT NULL CHECK (feeling_level IN (1, 2, 3)),
        notes         TEXT
      )
    ''');

    await _createSettingsTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createSettingsTable(db);
    }
  }

  Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableAppSettings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // ---------------- App settings ----------------

  Future<bool> getBoolSetting(String key, {bool defaultValue = false}) async {
    final db = await database;
    final rows = await db.query(
      tableAppSettings,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return defaultValue;
    return rows.first['value'] == 'true';
  }

  Future<void> setBoolSetting(String key, bool value) async {
    final db = await database;
    await db.insert(
      tableAppSettings,
      {'key': key, 'value': value ? 'true' : 'false'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------- User profile ----------------

  /// بيحفظ الحالة الصحية أول مرة، وبيحدّثها في أي مرة بعد كده.
  Future<void> saveUserProfile(String conditionType) async {
    final db = await database;
    final profile = UserProfile(
      id: _profileId,
      conditionType: conditionType,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await db.insert(
      tableUserProfile,
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserProfile?> getUserProfile() async {
    final db = await database;
    final rows = await db.query(tableUserProfile,
        where: 'id = ?', whereArgs: [_profileId], limit: 1);
    return rows.isEmpty ? null : UserProfile.fromMap(rows.first);
  }

  // ---------------- Air quality ----------------

  Future<int> insertAirQuality(AirQualityLog log) async {
    final db = await database;
    return db.insert(tableAirQuality, log.toMap());
  }

  /// بيمنع تكرار حفظ نفس الساعة لو المستخدم فتح التطبيق كذا مرة.
  Future<bool> hasAirQualityReading(String date, int hour) async {
    final db = await database;
    final rows = await db.query(tableAirQuality,
        columns: ['id'],
        where: 'date = ? AND hour = ?',
        whereArgs: [date, hour],
        limit: 1);
    return rows.isNotEmpty;
  }

  // ---------------- Symptoms ----------------

  /// لو فيه تسجيل لنفس اليوم بيتحدّث، غير كده بيتضاف جديد.
  /// (update ثم insert جوه transaction بدل ON CONFLICT عشان أجهزة
  /// الأندرويد القديمة اللي نسخة SQLite فيها أقدم من 3.24)
  Future<void> upsertSymptom(SymptomLog log) async {
    final db = await database;
    await db.transaction((txn) async {
      final values = log.toMap()..remove('id');
      final updated = await txn.update(
        tableSymptoms,
        values,
        where: 'date = ?',
        whereArgs: [log.date],
      );
      if (updated == 0) {
        await txn.insert(tableSymptoms, values);
      }
    });
  }

  // ---------------- Correlation ----------------

  /// - badAirDays: عدد الأيام اللي فيها قراءة aqi > 100 وفيها تسجيل أعراض.
  /// - sickDays: من ضمنهم، عدد الأيام اللي المستخدم سجل فيها feeling_level = 3.
  Future<Map<String, int>> getCorrelationStats() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT
        COUNT(DISTINCT a.date) AS bad_air_days,
        COUNT(DISTINCT CASE WHEN s.feeling_level = 3 THEN a.date END) AS sick_days
      FROM $tableAirQuality a
      INNER JOIN $tableSymptoms s ON s.date = a.date
      WHERE a.aqi > 100
    ''');

    final row = result.first;
    return {
      'badAirDays': (row['bad_air_days'] as int?) ?? 0,
      'sickDays': (row['sick_days'] as int?) ?? 0,
    };
  }

  // ---------------- Weekly / 14-day logs ----------------

  /// بيرجع آخر 14 يوم من قراءات جودة الهوا وسجلات الأعراض لرسم الشارت والتقرير.
  Future<WeeklyLogs> getWeeklyLogs() async {      
    final db = await database;
    final cutoff = DateTime.now().subtract(const Duration(days: 13));
    final cutoffDate =
        '${cutoff.year.toString().padLeft(4, '0')}-'
        '${cutoff.month.toString().padLeft(2, '0')}-'
        '${cutoff.day.toString().padLeft(2, '0')}';

    final airRows = await db.query(
      tableAirQuality,
      where: 'date >= ?',
      whereArgs: [cutoffDate],
      orderBy: 'date ASC, hour ASC',
    );
    final symptomRows = await db.query(
      tableSymptoms,
      where: 'date >= ?',
      whereArgs: [cutoffDate],
      orderBy: 'date ASC',
    );

    return WeeklyLogs(
      airQuality: airRows.map(AirQualityLog.fromMap).toList(),
      symptoms: symptomRows.map(SymptomLog.fromMap).toList(),
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

class WeeklyLogs {
  final List<AirQualityLog> airQuality;
  final List<SymptomLog> symptoms;

  const WeeklyLogs({
    required this.airQuality,
    required this.symptoms,
  });
}
