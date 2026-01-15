import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:injectable/injectable.dart';
import '../data/database/database_service.dart';
import 'google_drive_backup_service.dart';
import 'icloud_backup_service.dart';
import 'test_backup_service.dart';

class BackupData {
  final String version;
  final int timestamp;
  final List<Map<String, dynamic>> cards;
  final List<Map<String, dynamic>> settings;
  final String platform;
  final String appVersion;

  BackupData({
    required this.version,
    required this.timestamp,
    required this.cards,
    required this.settings,
    required this.platform,
    required this.appVersion,
  });

  Map<String, dynamic> toJson() => {
        'version': version,
        'timestamp': timestamp,
        'cards': cards,
        'settings': settings,
        'platform': platform,
        'appVersion': appVersion,
        'formatVersion': '1.0', // For import/export compatibility
      };

  factory BackupData.fromJson(Map<String, dynamic> json) => BackupData(
        version: json['version'] as String,
        timestamp: json['timestamp'] as int,
        cards: List<Map<String, dynamic>>.from(json['cards'] as List),
        settings: List<Map<String, dynamic>>.from(json['settings'] as List),
        platform: json['platform'] as String? ?? 'unknown',
        appVersion: json['appVersion'] as String? ?? '1.0.0',
      );

  /// Create BackupData suitable for import/export
  /// This ensures compatibility between cloud backup and import/export features
  static BackupData forExport({
    required List<Map<String, dynamic>> cards,
    required List<Map<String, dynamic>> settings,
    String? customVersion,
  }) {
    return BackupData(
      version: customVersion ?? '1.0',
      timestamp: DateTime.now().millisecondsSinceEpoch,
      cards: cards,
      settings: settings,
      platform: Platform.isIOS ? 'ios' : 'android',
      appVersion: '1.0.0', // Should be fetched from package_info
    );
  }
}

abstract class CloudBackupService {
  /// Check if user is signed in to cloud service
  Future<bool> isSignedIn();

  /// Get current signed-in user info (returns display name or email)
  Future<String?> getCurrentUser();

  /// Sign in to cloud service
  Future<bool> signIn();

  /// Sign out from cloud service
  Future<void> signOut();

  /// Create a backup and upload to cloud
  Future<void> createBackup();

  /// Restore from the latest backup
  Future<void> restoreFromBackup();

  /// List all available backups
  Future<List<Map<String, dynamic>>> listBackups();

  /// Delete a specific backup
  Future<void> deleteBackup(String backupId);

  /// Get the cloud service name for UI display
  String get serviceName;
}

@singleton
class PlatformCloudBackupService implements CloudBackupService {
  final CloudBackupService _platformService;

  final DatabaseService _database;

  PlatformCloudBackupService._(this._platformService, this._database);

  @factoryMethod
  static PlatformCloudBackupService create(
    GoogleDriveBackupService googleDriveService,
    ICloudBackupService iCloudService,
    TestBackupService testBackupService,
    DatabaseService database,
  ) {
    // Use platform-specific services for production functionality
    if (Platform.isIOS) {
      return PlatformCloudBackupService._(iCloudService, database);
    } else {
      return PlatformCloudBackupService._(googleDriveService, database);
    }
  }

  @override
  Future<bool> isSignedIn() => _platformService.isSignedIn();

  @override
  Future<String?> getCurrentUser() => _platformService.getCurrentUser();

  @override
  Future<bool> signIn() => _platformService.signIn();

  @override
  Future<void> signOut() => _platformService.signOut();

  @override
  Future<void> createBackup() => _platformService.createBackup();

  @override
  Future<void> restoreFromBackup() => _platformService.restoreFromBackup();

  @override
  Future<List<Map<String, dynamic>>> listBackups() => _platformService.listBackups();

  @override
  Future<void> deleteBackup(String backupId) => _platformService.deleteBackup(backupId);

  @override
  String get serviceName => _platformService.serviceName;

  /// Export data in the same format used for cloud backup
  /// This ensures import/export compatibility
  Future<BackupData> exportData() async {
    final cards = await _getAllEncryptedCards();
    final settings = await _getAllEncryptedSettings();

    // Convert binary data to base64 strings for JSON serialization
    final processedCards = cards.map((card) => _processRowForExport(card)).toList();
    final processedSettings = settings.map((setting) => _processRowForExport(setting)).toList();

    return BackupData.forExport(
      cards: processedCards,
      settings: processedSettings,
    );
  }

  /// Import data from the same format used for cloud backup
  /// This ensures import/export compatibility
  Future<void> importData(BackupData backupData) async {
    // Convert base64 strings back to binary data for database storage
    final processedCards = backupData.cards.map((card) => _processRowForImport(card)).toList();
    final processedSettings = backupData.settings.map((setting) => _processRowForImport(setting)).toList();

    final processedBackupData = BackupData(
      version: backupData.version,
      timestamp: backupData.timestamp,
      cards: processedCards,
      settings: processedSettings,
      platform: backupData.platform,
      appVersion: backupData.appVersion,
    );

    await _restoreToDatabase(processedBackupData);
  }

  /// Common methods used by both platform services
  Future<List<Map<String, dynamic>>> _getAllEncryptedCards() async {
    final db = await _database.database;
    return await db.query('cards');
  }

  Future<List<Map<String, dynamic>>> _getAllEncryptedSettings() async {
    final db = await _database.database;
    return await db.query('settings');
  }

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

  /// Process a database row for export by converting binary data to base64
  Map<String, dynamic> _processRowForExport(Map<String, dynamic> row) {
    final processed = <String, dynamic>{};

    for (final entry in row.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value is Uint8List) {
        // Convert binary data to base64 string for JSON serialization
        processed[key] = base64Encode(value);
      } else {
        processed[key] = value;
      }
    }

    return processed;
  }

  /// Process a database row for import by converting base64 strings back to binary
  Map<String, dynamic> _processRowForImport(Map<String, dynamic> row) {
    final processed = <String, dynamic>{};

    for (final entry in row.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value is String && _isBinaryField(key)) {
        try {
          // Convert base64 string back to binary data
          processed[key] = base64Decode(value);
        } catch (e) {
          // If base64 decode fails, keep as string (might be a regular text field)
          processed[key] = value;
        }
      } else {
        processed[key] = value;
      }
    }

    return processed;
  }

  /// Check if a field typically contains binary data
  bool _isBinaryField(String fieldName) {
    // Common binary field names in encrypted databases
    final binaryFields = [
      'encrypted_data',
      'iv',
      'salt',
      'auth_tag',
      'data',
      'content',
      'value',
    ];

    final lowerFieldName = fieldName.toLowerCase();
    return binaryFields.any((field) => lowerFieldName.contains(field));
  }
}