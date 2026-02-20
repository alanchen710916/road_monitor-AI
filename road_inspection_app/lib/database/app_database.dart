import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:logger/logger.dart';

import '../config/app_config.dart';

/// 应用数据库
/// 管理SQLite数据库的初始化和版本控制
class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  static Database? _database;
  final Logger _logger = Logger();
  
  factory AppDatabase() => _instance;
  AppDatabase._internal();
  
  /// 获取数据库实例
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }
  
  /// 初始化数据库
  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, AppConfig.databaseName);
    
    _logger.i('初始化数据库: $path');
    
    return await openDatabase(
      path,
      version: AppConfig.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }
  
  /// 创建数据库表
  Future<void> _onCreate(Database db, int version) async {
    _logger.i('创建数据库表');
    
    // 巡检记录表
    await db.execute('''
      CREATE TABLE inspections (
        id TEXT PRIMARY KEY,
        road_code TEXT NOT NULL,
        road_name TEXT,
        stake_number TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        disease_type TEXT NOT NULL,
        disease_subtype TEXT,
        severity TEXT NOT NULL,
        photo_path TEXT NOT NULL,
        description TEXT,
        ai_analysis_result TEXT,
        status INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL,
        synced_at INTEGER
      )
    ''');
    
    // 道路信息表
    await db.execute('''
      CREATE TABLE roads (
        id TEXT PRIMARY KEY,
        code TEXT UNIQUE NOT NULL,
        name TEXT NOT NULL,
        type TEXT,
        level TEXT,
        province TEXT,
        city TEXT,
        district TEXT,
        build_year INTEGER,
        maintain_unit TEXT,
        asphalt_type TEXT,
        gradation TEXT,
        start_latitude REAL,
        start_longitude REAL,
        end_latitude REAL,
        end_longitude REAL,
        total_length REAL,
        updated_at INTEGER
      )
    ''');
    
    // 病害信息表
    await db.execute('''
      CREATE TABLE diseases (
        id TEXT PRIMARY KEY,
        inspection_id TEXT NOT NULL,
        type TEXT NOT NULL,
        subtype TEXT,
        length REAL,
        width REAL,
        depth REAL,
        area REAL,
        confidence REAL,
        ai_suggestion TEXT,
        treatment_suggestion TEXT,
        estimated_cost REAL,
        urgency_level TEXT,
        FOREIGN KEY (inspection_id) REFERENCES inspections (id)
      )
    ''');
    
    // 同步队列表
    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        data TEXT NOT NULL,
        retry_count INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL,
        last_attempt_at INTEGER
      )
    ''');
    
    // 创建索引
    await db.execute('CREATE INDEX idx_inspections_road ON inspections(road_code)');
    await db.execute('CREATE INDEX idx_inspections_status ON inspections(status)');
    await db.execute('CREATE INDEX idx_inspections_created ON inspections(created_at)');
    await db.execute('CREATE INDEX idx_roads_code ON roads(code)');
    await db.execute('CREATE INDEX idx_diseases_inspection ON diseases(inspection_id)');
    await db.execute('CREATE INDEX idx_sync_queue_type ON sync_queue(entity_type)');
    
    _logger.i('数据库表创建完成');
  }
  
  /// 数据库升级
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    _logger.i('数据库升级: $oldVersion -> $newVersion');
    // 数据库升级逻辑
  }
  
  /// 关闭数据库
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
    _logger.i('数据库已关闭');
  }
  
  /// 删除数据库
  Future<void> deleteDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, AppConfig.databaseName);
    await databaseFactory.deleteDatabase(path);
    _database = null;
    _logger.i('数据库已删除');
  }
}
