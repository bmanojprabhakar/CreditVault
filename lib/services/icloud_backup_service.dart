import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import '../data/database/database_service.dart';
import 'auth_service.dart';
import 'encryption_service.dart';
import 'platform_cloud_backup_service.dart';

@singleton
class ICloudBackupService implements CloudBackupService {
  final EncryptionService _encryption;
  final DatabaseService _database;
  final AuthService _auth;

  ICloudBackupService(this._encryption, this._database, this._auth);

  @override
  String get serviceName => 'iCloud';

  @override
  Future<bool> isSignedIn() async {
    // For iCloud, we consider the user "signed in" if the app has access to the Documents directory
    // and iCloud Drive is enabled. This is a simplified check.
    try {
      if (!Platform.isIOS) return false;

      final documentsDir = await getApplicationDocumentsDirectory();
      return documentsDir.existsSync();
    } catch (e) {
      debugPrint('Error checking iCloud availability: $e');
      return false;
    }
  }

  @override
  Future<String?> getCurrentUser() async {
    // iCloud doesn't provide user info through the app
    // We return a generic message
    return Platform.isIOS ? 'iCloud User' : null;
  }

  @override
  Future<bool> signIn() async {
    // For iCloud, there's no explicit sign-in process
    // The user must be signed into iCloud at the device level
    if (!Platform.isIOS) {
      throw Exception('iCloud is only available on iOS devices');
    }

    final isAvailable = await isSignedIn();
    if (!isAvailable) {
      throw Exception('iCloud is not available. Please ensure you are signed into iCloud and iCloud Drive is enabled in Settings.');
    }

    return true;
  }

  @override
  Future<void> signOut() async {
    // For iCloud, we can't programmatically sign out
    // We can only clear our local backup files
    try {
      final backups = await listBackups();
      for (final backup in backups) {
        await deleteBackup(backup['id'] as String);
      }
    } catch (e) {
      debugPrint('Error clearing iCloud backups: $e');
      throw Exception('Failed to clear iCloud backups: ${e.toString()}');
    }
  }

  @override
  Future<void> createBackup() async {
    if (!Platform.isIOS) {
      throw Exception('iCloud backup is only available on iOS devices');
    }

    if (!await isSignedIn()) {
      throw Exception('iCloud is not available');
    }

    try {
      // Get all data from database
      final cardsData = await _getAllEncryptedCards();
      final settingsData = await _getAllEncryptedSettings();

      // Create backup package with platform info
      final backupData = BackupData.forExport(
        cards: cardsData,
        settings: settingsData,
      );

      // Encrypt entire backup with user's master key
      final masterKey = _auth.getMasterKey();
      final backupJson = json.encode(backupData.toJson());
      final encryptedBackup = await _encryption.encryptData(backupJson, masterKey);

      // Save to iCloud Documents directory
      await _saveToICloud(encryptedBackup);
    } catch (e) {
      debugPrint('iCloud backup creation error: $e');
      throw Exception('Failed to create iCloud backup: ${e.toString()}');
    }
  }

  @override
  Future<void> restoreFromBackup() async {
    if (!Platform.isIOS) {
      throw Exception('iCloud backup is only available on iOS devices');
    }

    if (!await isSignedIn()) {
      throw Exception('iCloud is not available');
    }

    try {
      // Download from iCloud
      final encryptedBackup = await _loadFromICloud();
      if (encryptedBackup == null) {
        throw Exception('No backup found in iCloud');
      }

      // Decrypt backup
      final masterKey = _auth.getMasterKey();
      final backupJson = await _encryption.decryptData(encryptedBackup, masterKey);
      final backupDataMap = json.decode(backupJson) as Map<String, dynamic>;
      final backupData = BackupData.fromJson(backupDataMap);

      // Restore to database
      await _restoreToDatabase(backupData);
    } catch (e) {
      debugPrint('iCloud backup restoration error: $e');
      throw Exception('Failed to restore from iCloud backup: ${e.toString()}');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> listBackups() async {
    if (!Platform.isIOS) {
      throw Exception('iCloud backup is only available on iOS devices');
    }

    if (!await isSignedIn()) {
      throw Exception('iCloud is not available');
    }

    try {
      final documentsDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${documentsDir.path}/Backups');

      if (!backupDir.existsSync()) {
        return [];
      }

      final backups = <Map<String, dynamic>>[];
      final files = backupDir.listSync().whereType<File>().where(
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

      return backups;
    } catch (e) {
      debugPrint('Error listing iCloud backups: $e');
      throw Exception('Failed to list iCloud backups: ${e.toString()}');
    }
  }

  @override
  Future<void> deleteBackup(String backupPath) async {
    if (!Platform.isIOS) {
      throw Exception('iCloud backup is only available on iOS devices');
    }

    try {
      final file = File(backupPath);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error deleting iCloud backup: $e');
      throw Exception('Failed to delete iCloud backup: ${e.toString()}');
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

  /// Save encrypted backup to iCloud Documents directory
  Future<void> _saveToICloud(EncryptedData encryptedBackup) async {
    try {
      final documentsDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${documentsDir.path}/Backups');

      // Create backup directory if it doesn't exist
      if (!backupDir.existsSync()) {
        backupDir.createSync(recursive: true);
      }

      // Create backup file
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final backupFile = File('${backupDir.path}/creditvault_backup_$timestamp.cvb');

      // Combine all encrypted data into a single byte array
      final backupBytes = <int>[
        ...encryptedBackup.salt,
        ...encryptedBackup.iv,
        ...encryptedBackup.authTag,
        ...encryptedBackup.data,
      ];

      // Write to file
      await backupFile.writeAsBytes(backupBytes);

      debugPrint('iCloud backup saved to: ${backupFile.path}');
    } catch (e) {
      debugPrint('iCloud save error: $e');
      throw Exception('Failed to save backup to iCloud: ${e.toString()}');
    }
  }

  /// Load latest encrypted backup from iCloud Documents directory
  Future<EncryptedData?> _loadFromICloud() async {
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
      debugPrint('iCloud load error: $e');
      throw Exception('Failed to load backup from iCloud: ${e.toString()}');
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