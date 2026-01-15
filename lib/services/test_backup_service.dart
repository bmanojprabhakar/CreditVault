import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import '../data/database/database_service.dart';
import 'auth_service.dart';
import 'encryption_service.dart';
import 'platform_cloud_backup_service.dart';

/// Test/Mock backup service for emulator testing
/// This service simulates cloud backup functionality without requiring actual cloud authentication
@singleton
class TestBackupService implements CloudBackupService {
  final EncryptionService _encryption;
  final DatabaseService _database;
  final AuthService _auth;

  bool _isSimulatedSignIn = false;

  TestBackupService(this._encryption, this._database, this._auth);

  @override
  String get serviceName => 'Test Cloud';

  @override
  Future<bool> isSignedIn() async {
    return _isSimulatedSignIn;
  }

  @override
  Future<String?> getCurrentUser() async {
    return _isSimulatedSignIn ? 'Test User (test@example.com)' : null;
  }

  @override
  Future<bool> signIn() async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 1000));

    // Simulate sign-in success
    _isSimulatedSignIn = true;
    debugPrint('Test backup service: Simulated sign-in successful');
    return true;
  }

  @override
  Future<void> signOut() async {
    _isSimulatedSignIn = false;
    debugPrint('Test backup service: Simulated sign-out successful');
  }

  @override
  Future<void> createBackup() async {
    if (!_isSimulatedSignIn) {
      throw Exception('Not signed in to Test Cloud');
    }

    try {
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 2000));

      // Get all data from database
      final cardsData = await _getAllEncryptedCards();
      final settingsData = await _getAllEncryptedSettings();

      // Create backup package
      final backupData = BackupData.forExport(
        cards: cardsData,
        settings: settingsData,
      );

      // Encrypt entire backup with user's master key
      final masterKey = _auth.getMasterKey();
      final backupJson = json.encode(backupData.toJson());
      final encryptedBackup = await _encryption.encryptData(backupJson, masterKey);

      // Save to local test directory (simulating cloud storage)
      await _saveToTestCloud(encryptedBackup);
      debugPrint('Test backup service: Backup created successfully');
    } catch (e) {
      debugPrint('Test backup creation error: $e');
      throw Exception('Failed to create test backup: ${e.toString()}');
    }
  }

  @override
  Future<void> restoreFromBackup() async {
    if (!_isSimulatedSignIn) {
      throw Exception('Not signed in to Test Cloud');
    }

    try {
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 2000));

      // Download from test cloud
      final encryptedBackup = await _loadFromTestCloud();
      if (encryptedBackup == null) {
        throw Exception('No backup found in Test Cloud');
      }

      // Decrypt backup
      final masterKey = _auth.getMasterKey();
      final backupJson = await _encryption.decryptData(encryptedBackup, masterKey);
      final backupDataMap = json.decode(backupJson) as Map<String, dynamic>;
      final backupData = BackupData.fromJson(backupDataMap);

      // Restore to database
      await _restoreToDatabase(backupData);
      debugPrint('Test backup service: Restore completed successfully');
    } catch (e) {
      debugPrint('Test backup restoration error: $e');
      throw Exception('Failed to restore from test backup: ${e.toString()}');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> listBackups() async {
    if (!_isSimulatedSignIn) {
      throw Exception('Not signed in to Test Cloud');
    }

    try {
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 1000));

      final testCloudDir = await _getTestCloudDirectory();
      if (!testCloudDir.existsSync()) {
        return [];
      }

      final backups = <Map<String, dynamic>>[];
      final files = testCloudDir.listSync().whereType<File>().where(
        (file) => file.path.endsWith('.cvb')
      ).toList();

      // Sort by modification time (newest first)
      files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      for (final file in files) {
        final stat = file.statSync();
        backups.add({
          'id': file.path,
          'name': file.path.split('/').last,
          'createdTime': stat.modified.toIso8601String(),
          'size': stat.size.toString(),
        });
      }

      debugPrint('Test backup service: Found ${backups.length} test backups');
      return backups;
    } catch (e) {
      debugPrint('Error listing test backups: $e');
      throw Exception('Failed to list test backups: ${e.toString()}');
    }
  }

  @override
  Future<void> deleteBackup(String backupPath) async {
    if (!_isSimulatedSignIn) {
      throw Exception('Not signed in to Test Cloud');
    }

    try {
      final file = File(backupPath);
      if (file.existsSync()) {
        await file.delete();
        debugPrint('Test backup service: Deleted backup $backupPath');
      }
    } catch (e) {
      debugPrint('Error deleting test backup: $e');
      throw Exception('Failed to delete test backup: ${e.toString()}');
    }
  }

  /// Get all encrypted cards from database
  Future<List<Map<String, dynamic>>> _getAllEncryptedCards() async {
    final db = await _database.database;
    return await db.query('cards');
  }

  /// Get all encrypted settings from database
  Future<List<Map<String, dynamic>>> _getAllEncryptedSettings() async {
    final db = await _database.database;
    return await db.query('settings');
  }

  /// Get test cloud directory (simulates cloud storage)
  Future<Directory> _getTestCloudDirectory() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    final testCloudDir = Directory('${documentsDir.path}/TestCloud');

    if (!testCloudDir.existsSync()) {
      testCloudDir.createSync(recursive: true);
    }

    return testCloudDir;
  }

  /// Save encrypted backup to test cloud directory
  Future<void> _saveToTestCloud(EncryptedData encryptedBackup) async {
    try {
      final testCloudDir = await _getTestCloudDirectory();

      // Create backup file
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final backupFile = File('${testCloudDir.path}/creditvault_test_backup_$timestamp.cvb');

      // Combine all encrypted data into a single byte array
      final backupBytes = <int>[
        ...encryptedBackup.salt,
        ...encryptedBackup.iv,
        ...encryptedBackup.authTag,
        ...encryptedBackup.data,
      ];

      // Write to file
      await backupFile.writeAsBytes(backupBytes);
      debugPrint('Test backup saved to: ${backupFile.path}');
    } catch (e) {
      debugPrint('Test cloud save error: $e');
      throw Exception('Failed to save backup to test cloud: ${e.toString()}');
    }
  }

  /// Load latest encrypted backup from test cloud directory
  Future<EncryptedData?> _loadFromTestCloud() async {
    try {
      final backups = await listBackups();
      if (backups.isEmpty) {
        return null;
      }

      // Get the latest backup
      final latestBackupPath = backups.first['id'] as String;
      final backupFile = File(latestBackupPath);

      if (!backupFile.existsSync()) {
        return null;
      }

      final bytes = await backupFile.readAsBytes();

      // Extract components (salt: 16 bytes, iv: 16 bytes, authTag: 16 bytes, data: rest)
      if (bytes.length < 48) {
        throw Exception('Invalid backup file format');
      }

      final salt = Uint8List.fromList(bytes.sublist(0, 16));
      final iv = Uint8List.fromList(bytes.sublist(16, 32));
      final authTag = Uint8List.fromList(bytes.sublist(32, 48));
      final data = Uint8List.fromList(bytes.sublist(48));

      return EncryptedData(
        salt: salt,
        iv: iv,
        authTag: authTag,
        data: data,
      );
    } catch (e) {
      debugPrint('Test cloud load error: $e');
      throw Exception('Failed to load backup from test cloud: ${e.toString()}');
    }
  }

  /// Restore backup data to database
  Future<void> _restoreToDatabase(BackupData backupData) async {
    final db = await _database.database;

    // Start transaction for atomic restore
    await db.transaction((txn) async {
      // Clear existing data
      await txn.delete('cards');
      await txn.delete('settings');

      // Restore cards
      for (final cardData in backupData.cards) {
        await txn.insert('cards', cardData);
      }

      // Restore settings
      for (final settingData in backupData.settings) {
        await txn.insert('settings', settingData);
      }
    });
  }
}