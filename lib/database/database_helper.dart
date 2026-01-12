import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/user.dart';
import '../models/package.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  
  DatabaseHelper._init();

  Future<Database?> get database async {
    if (kIsWeb) {
      // Web menggunakan SharedPreferences sebagai storage
      return null;
    }
    
    if (_database != null) return _database!;
    _database = await _initDB('package_manager.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';

    await db.execute('''
      CREATE TABLE users (
        id $idType,
        username $textType,
        password $textType
      )
    ''');

    await db.execute('''
      CREATE TABLE packages (
        id $idType,
        trackingNumber $textType,
        senderName $textType,
        recipientName $textType,
        recipientAddress $textType,
        recipientPhone $textType,
        description $textType,
        weight $realType,
        status $textType,
        createdAt $textType
      )
    ''');

    // Insert default user
    await db.insert('users', {
      'username': 'admin',
      'password': 'admin123',
    });
  }

  // === WEB STORAGE (SharedPreferences) ===
  static const String _usersKey = 'users_web';
  static const String _packagesKey = 'packages_web';
  static const String _packageIdKey = 'package_id_counter_web';

  Future<void> _initWebStorage() async {
    if (!kIsWeb) return;
    
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    
    if (usersJson == null) {
      // Initialize default user for web
      final defaultUser = [
        {'id': 1, 'username': 'admin', 'password': 'admin123'}
      ];
      await prefs.setString(_usersKey, json.encode(defaultUser));
      await prefs.setString(_packagesKey, json.encode([]));
      await prefs.setInt(_packageIdKey, 1);
    }
  }

  // === USER OPERATIONS ===
  Future<User?> login(String username, String password) async {
    if (kIsWeb) {
      return await _loginWeb(username, password);
    } else {
      return await _loginMobile(username, password);
    }
  }

  Future<User?> _loginWeb(String username, String password) async {
    await _initWebStorage();
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    
    if (usersJson == null) return null;
    
    final List<dynamic> usersList = json.decode(usersJson);
    final users = usersList.map((json) => User.fromMap(json)).toList();
    
    try {
      return users.firstWhere(
        (user) => user.username == username && user.password == password,
      );
    } catch (e) {
      return null;
    }
  }

  Future<User?> _loginMobile(String username, String password) async {
    final db = await instance.database;
    if (db == null) return null;
    
    final maps = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );

    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  // === PACKAGE OPERATIONS ===
  Future<Package> createPackage(Package package) async {
    if (kIsWeb) {
      return await _createPackageWeb(package);
    } else {
      return await _createPackageMobile(package);
    }
  }

  Future<Package> _createPackageWeb(Package package) async {
    final prefs = await SharedPreferences.getInstance();
    final packagesJson = prefs.getString(_packagesKey) ?? '[]';
    final List<dynamic> packagesList = json.decode(packagesJson);
    
    int nextId = prefs.getInt(_packageIdKey) ?? 1;
    final newPackage = package.copyWith(id: nextId);
    
    packagesList.insert(0, newPackage.toMap());
    await prefs.setString(_packagesKey, json.encode(packagesList));
    await prefs.setInt(_packageIdKey, nextId + 1);
    
    return newPackage;
  }

  Future<Package> _createPackageMobile(Package package) async {
    final db = await instance.database;
    if (db == null) throw Exception('Database not initialized');
    
    final id = await db.insert('packages', package.toMap());
    return package.copyWith(id: id);
  }

  Future<List<Package>> getAllPackages() async {
    if (kIsWeb) {
      return await _getAllPackagesWeb();
    } else {
      return await _getAllPackagesMobile();
    }
  }

  Future<List<Package>> _getAllPackagesWeb() async {
    await _initWebStorage();
    final prefs = await SharedPreferences.getInstance();
    final packagesJson = prefs.getString(_packagesKey) ?? '[]';
    final List<dynamic> packagesList = json.decode(packagesJson);
    return packagesList.map((json) => Package.fromMap(json)).toList();
  }

  Future<List<Package>> _getAllPackagesMobile() async {
    final db = await instance.database;
    if (db == null) return [];
    
    const orderBy = 'createdAt DESC';
    final result = await db.query('packages', orderBy: orderBy);
    return result.map((json) => Package.fromMap(json)).toList();
  }

  Future<Package?> getPackageById(int id) async {
    if (kIsWeb) {
      return await _getPackageByIdWeb(id);
    } else {
      return await _getPackageByIdMobile(id);
    }
  }

  Future<Package?> _getPackageByIdWeb(int id) async {
    final packages = await getAllPackages();
    try {
      return packages.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<Package?> _getPackageByIdMobile(int id) async {
    final db = await instance.database;
    if (db == null) return null;
    
    final maps = await db.query(
      'packages',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Package.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updatePackage(Package package) async {
    if (kIsWeb) {
      return await _updatePackageWeb(package);
    } else {
      return await _updatePackageMobile(package);
    }
  }

  Future<int> _updatePackageWeb(Package package) async {
    final prefs = await SharedPreferences.getInstance();
    final packagesJson = prefs.getString(_packagesKey) ?? '[]';
    final List<dynamic> packagesList = json.decode(packagesJson);
    
    final index = packagesList.indexWhere((p) => p['id'] == package.id);
    if (index != -1) {
      packagesList[index] = package.toMap();
      await prefs.setString(_packagesKey, json.encode(packagesList));
      return 1;
    }
    return 0;
  }

  Future<int> _updatePackageMobile(Package package) async {
    final db = await instance.database;
    if (db == null) return 0;
    
    return db.update(
      'packages',
      package.toMap(),
      where: 'id = ?',
      whereArgs: [package.id],
    );
  }

  Future<int> deletePackage(int id) async {
    if (kIsWeb) {
      return await _deletePackageWeb(id);
    } else {
      return await _deletePackageMobile(id);
    }
  }

  Future<int> _deletePackageWeb(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final packagesJson = prefs.getString(_packagesKey) ?? '[]';
    final List<dynamic> packagesList = json.decode(packagesJson);
    
    final originalLength = packagesList.length;
    packagesList.removeWhere((p) => p['id'] == id);
    
    if (packagesList.length < originalLength) {
      await prefs.setString(_packagesKey, json.encode(packagesList));
      return 1;
    }
    return 0;
  }

  Future<int> _deletePackageMobile(int id) async {
    final db = await instance.database;
    if (db == null) return 0;
    
    return await db.delete(
      'packages',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Package>> searchPackages(String query) async {
    final packages = await getAllPackages();
    return packages.where((package) {
      return package.trackingNumber.toLowerCase().contains(query.toLowerCase()) ||
             package.recipientName.toLowerCase().contains(query.toLowerCase());
    }).toList();
  }

  Future close() async {
    if (!kIsWeb) {
      final db = await instance.database;
      db?.close();
    }
  }
}