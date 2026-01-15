import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

@singleton
class DatabaseService {
  static Database? _database;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getDatabasesPath();
    final path = '$documentsDirectory/creditvault.db';

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
      password: await _getDatabasePassword(),
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cards (
        id TEXT PRIMARY KEY,
        encrypted_data BLOB NOT NULL,
        salt BLOB NOT NULL,
        iv BLOB NOT NULL,
        auth_tag BLOB NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        encrypted_value BLOB,
        salt BLOB,
        iv BLOB,
        auth_tag BLOB,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<String> _getDatabasePassword() async {
    String? password = await _secureStorage.read(key: 'db_password');

    if (password == null) {
      password = _generateSecurePassword();
      await _secureStorage.write(key: 'db_password', value: password);
    }

    return password;
  }

  String _generateSecurePassword() {
    final random = Random.secure();
    return base64Encode(List<int>.generate(32, (i) => random.nextInt(256)));
  }

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}