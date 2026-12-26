import 'package:sqflite_common/sqflite.dart';

import 'powerplan_database_factory.dart';

class PowerPlanDatabase {
  PowerPlanDatabase({this.path = 'powerplan.db', DatabaseFactory? factory})
      : _factory = factory;

  static const currentVersion = 4;
  final String path;
  final DatabaseFactory? _factory;
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await (_factory ?? powerPlanDatabaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: currentVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return _database!;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> deleteDatabase() async {
    await close();
    await (_factory ?? powerPlanDatabaseFactory).deleteDatabase(path);
  }

  Future<void> initializeSampleData() async {
    final db = await database;
    await db.transaction((txn) async {
      final metadata = await txn.query(
        'metadata',
        where: 'key = ?',
        whereArgs: ['sample_data_initialized'],
        limit: 1,
      );
      if (metadata.isNotEmpty) return;

      await txn.insert('appliances', {
        'id': 'sample-ceiling-fan',
        'name': 'Sample Ceiling Fan',
        'category': 'ceilingFan',
        'watts': 75,
        'quantity': 2,
        'daily_hours': 8,
        'days_per_month': 30,
        'is_enabled': 1,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      await txn.insert('appliances', {
        'id': 'sample-refrigerator',
        'name': 'Sample Refrigerator',
        'category': 'refrigerator',
        'watts': 150,
        'quantity': 1,
        'daily_hours': 24,
        'days_per_month': 30,
        'is_enabled': 1,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      const tariffs = <Map<String, Object?>>[
        {
          'id': 'tn-sample-s1',
          'label': 'Slab 1 (0-100)',
          'min_kwh': 0.0,
          'max_kwh': 100.0,
          'rate_per_kwh': 3.5,
          'fixed_charge': 50.0,
          'provider': 'Sample Tamil Nadu configuration',
          'region': 'Tamil Nadu',
          'effective_date': null,
          'calculation_method': 'progressive',
          'is_active': 1,
        },
        {
          'id': 'tn-sample-s2',
          'label': 'Slab 2 (101-200)',
          'min_kwh': 100.0,
          'max_kwh': 200.0,
          'rate_per_kwh': 5.0,
          'fixed_charge': 50.0,
          'provider': 'Sample Tamil Nadu configuration',
          'region': 'Tamil Nadu',
          'effective_date': null,
          'calculation_method': 'progressive',
          'is_active': 1,
        },
        {
          'id': 'tn-sample-s3',
          'label': 'Slab 3 (201-400)',
          'min_kwh': 200.0,
          'max_kwh': 400.0,
          'rate_per_kwh': 7.0,
          'fixed_charge': 50.0,
          'provider': 'Sample Tamil Nadu configuration',
          'region': 'Tamil Nadu',
          'effective_date': null,
          'calculation_method': 'progressive',
          'is_active': 1,
        },
        {
          'id': 'tn-sample-s4',
          'label': 'Slab 4 (401+)',
          'min_kwh': 400.0,
          'max_kwh': null,
          'rate_per_kwh': 9.0,
          'fixed_charge': 50.0,
          'provider': 'Sample Tamil Nadu configuration',
          'region': 'Tamil Nadu',
          'effective_date': null,
          'calculation_method': 'progressive',
          'is_active': 1,
        },
      ];
      for (final tariff in tariffs) {
        await txn.insert('tariffs', tariff);
      }

      final now = DateTime.now();
      await txn.insert('meter_readings', {
        'id': 'sample-meter-previous',
        'previous_reading': 1000.0,
        'current_reading': 1125.0,
        'reading_date':
            now.subtract(const Duration(days: 30)).toIso8601String(),
        'billing_period_start':
            now.subtract(const Duration(days: 30)).toIso8601String(),
        'billing_period_end': now.toIso8601String(),
        'note': 'Sample meter reading',
        'is_meter_reset': 0,
        'created_at': now.toIso8601String(),
      });

      await txn.insert(
        'metadata',
        {'key': 'sample_data_initialized', 'value': 'true'},
      );
    });
  }

  Future<void> markSampleDataInitialized() async {
    final db = await database;
    await db.insert(
      'metadata',
      {'key': 'sample_data_initialized', 'value': 'true'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE appliances (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          category TEXT NOT NULL,
          watts REAL NOT NULL,
          quantity INTEGER NOT NULL,
          daily_hours REAL NOT NULL,
          days_per_month INTEGER NOT NULL,
          is_enabled INTEGER NOT NULL DEFAULT 1,
          created_at TEXT,
          updated_at TEXT
        )
      ''');
      await txn.execute('''
        CREATE TABLE meter_readings (
          id TEXT PRIMARY KEY,
          previous_reading REAL NOT NULL,
          current_reading REAL NOT NULL,
          reading_date TEXT NOT NULL,
          billing_period_start TEXT NOT NULL,
          billing_period_end TEXT NOT NULL,
          note TEXT,
          is_meter_reset INTEGER NOT NULL DEFAULT 0,
          created_at TEXT,
          UNIQUE(reading_date)
        )
      ''');
      await txn.execute('''
        CREATE TABLE tariffs (
          id TEXT PRIMARY KEY,
          label TEXT NOT NULL,
          min_kwh REAL NOT NULL,
          max_kwh REAL,
          rate_per_kwh REAL NOT NULL,
          fixed_charge REAL NOT NULL DEFAULT 0,
          provider TEXT,
          region TEXT,
          effective_date TEXT,
          expiry_date TEXT,
          calculation_method TEXT NOT NULL DEFAULT 'progressive',
          is_active INTEGER NOT NULL DEFAULT 1
        )
      ''');
      await txn.execute('''
        CREATE TABLE bills (
          id TEXT PRIMARY KEY,
          billing_period_start TEXT NOT NULL,
          billing_period_end TEXT NOT NULL,
          units_consumed REAL NOT NULL,
          energy_charges REAL NOT NULL,
          fixed_charges REAL NOT NULL,
          additional_charges REAL NOT NULL DEFAULT 0,
          taxes REAL NOT NULL DEFAULT 0,
          total_bill REAL NOT NULL,
          tariff_reference TEXT NOT NULL,
          calculation_date TEXT NOT NULL,
          actual_bill_amount REAL,
          breakdown_json TEXT,
          tariff_version TEXT,
          source TEXT NOT NULL DEFAULT 'estimate',
          additional_metadata TEXT,
          duplicate_key TEXT
        )
      ''');
      await txn.execute('''
        CREATE TABLE consumption_history (
          id TEXT PRIMARY KEY,
          date TEXT NOT NULL,
          daily_consumption REAL NOT NULL,
          monthly_consumption REAL NOT NULL DEFAULT 0,
          source TEXT NOT NULL,
          appliance_id TEXT,
          meter_reading_id TEXT,
          UNIQUE(date, source, appliance_id, meter_reading_id)
        )
      ''');
      await txn.execute('''
        CREATE TABLE household_settings (
          id TEXT PRIMARY KEY,
          user_profile TEXT,
          household_name TEXT,
          household_size INTEGER NOT NULL DEFAULT 1,
          location TEXT,
          electricity_provider TEXT,
          tariff_category TEXT,
          meter_number TEXT,
          preferences_json TEXT
        )
      ''');
      await txn.execute('''
        CREATE TABLE energy_saving_recommendations (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          estimated_units_saved REAL NOT NULL,
          estimated_money_saved REAL,
          created_at TEXT NOT NULL,
          is_completed INTEGER NOT NULL DEFAULT 0
          ,is_dismissed INTEGER NOT NULL DEFAULT 0
          ,reason TEXT NOT NULL DEFAULT ''
          ,suggested_action TEXT NOT NULL DEFAULT ''
          ,appliance_id TEXT
          ,appliance_name TEXT
          ,priority TEXT NOT NULL DEFAULT 'medium'
          ,assumptions TEXT NOT NULL DEFAULT ''
        )
      ''');
      await txn.execute('''
        CREATE TABLE metadata (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
      await txn.execute(
        'CREATE INDEX idx_meter_readings_date ON meter_readings(reading_date)',
      );
      await txn.execute(
        'CREATE INDEX idx_tariffs_effective_date ON tariffs(effective_date)',
      );
      await txn.execute(
        'CREATE INDEX idx_bills_period ON bills(billing_period_start, billing_period_end)',
      );
      await txn.execute(
        'CREATE UNIQUE INDEX uq_bills_duplicate_key '
        'ON bills(duplicate_key) WHERE duplicate_key IS NOT NULL',
      );
      await txn.execute(
        'CREATE INDEX idx_consumption_date ON consumption_history(date)',
      );
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE bills ADD COLUMN breakdown_json TEXT',
      );
      await db.execute(
        'ALTER TABLE bills ADD COLUMN tariff_version TEXT',
      );
      await db.execute(
        "ALTER TABLE bills ADD COLUMN source TEXT NOT NULL DEFAULT 'estimate'",
      );
      await db.execute(
        'ALTER TABLE bills ADD COLUMN additional_metadata TEXT',
      );
      await db.execute(
        'ALTER TABLE bills ADD COLUMN duplicate_key TEXT',
      );
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS uq_bills_duplicate_key '
        'ON bills(duplicate_key) WHERE duplicate_key IS NOT NULL',
      );
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE tariffs ADD COLUMN expiry_date TEXT');
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE energy_saving_recommendations '
        'ADD COLUMN is_dismissed INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE energy_saving_recommendations '
        "ADD COLUMN reason TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        'ALTER TABLE energy_saving_recommendations '
        "ADD COLUMN suggested_action TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        'ALTER TABLE energy_saving_recommendations ADD COLUMN appliance_id TEXT',
      );
      await db.execute(
        'ALTER TABLE energy_saving_recommendations '
        'ADD COLUMN appliance_name TEXT',
      );
      await db.execute(
        'ALTER TABLE energy_saving_recommendations '
        "ADD COLUMN priority TEXT NOT NULL DEFAULT 'medium'",
      );
      await db.execute(
        'ALTER TABLE energy_saving_recommendations '
        "ADD COLUMN assumptions TEXT NOT NULL DEFAULT ''",
      );
    }
  }
}
