import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import '../data/database/database_service.dart';
import 'auth_service.dart';
import 'encryption_service.dart';
import 'platform_cloud_backup_service.dart';

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }

  @override
  void close() {
    _client.close();
  }
}

@singleton
class GoogleDriveBackupService implements CloudBackupService {
  static const List<String> _scopes = [
    'https://www.googleapis.com/auth/drive.file',
    'https://www.googleapis.com/auth/drive.appdata',
  ];

  late final GoogleSignIn _googleSignIn;
  final EncryptionService _encryption;
  final DatabaseService _database;
  final AuthService _auth;

  GoogleDriveBackupService(this._encryption, this._database, this._auth) {
    // Configure Google Sign-In with better emulator support
    _googleSignIn = GoogleSignIn(
      scopes: _scopes,
      // For testing in emulator, we use a simplified approach
      // In production, configure proper OAuth client IDs in Google Cloud Console
    );
  }

  @override
  String get serviceName => 'Google Drive';

  @override
  Future<bool> isSignedIn() async {
    try {
      return await _googleSignIn.isSignedIn();
    } catch (e) {
      debugPrint('Error checking Google sign-in status: $e');
      return false;
    }
  }

  @override
  Future<String?> getCurrentUser() async {
    final user = _googleSignIn.currentUser;
    return user?.displayName ?? user?.email;
  }

  @override
  Future<bool> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      return account != null;
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      throw Exception('Failed to sign in to Google Drive: ${e.toString()}');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('Google Sign-Out error: $e');
      throw Exception('Failed to sign out from Google Drive: ${e.toString()}');
    }
  }

  @override
  Future<void> createBackup() async {
    if (!await isSignedIn()) {
      throw Exception('Not signed in to Google Drive');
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

      // Upload to Google Drive
      await _uploadToDrive(encryptedBackup);
    } catch (e) {
      debugPrint('Backup creation error: $e');
      throw Exception('Failed to create backup: ${e.toString()}');
    }
  }

  @override
  Future<void> restoreFromBackup() async {
    if (!await isSignedIn()) {
      throw Exception('Not signed in to Google Drive');
    }

    try {
      // Download from Google Drive
      final encryptedBackup = await _downloadFromDrive();
      if (encryptedBackup == null) {
        throw Exception('No backup found on Google Drive');
      }

      // Decrypt backup
      final masterKey = _auth.getMasterKey();
      final backupJson = await _encryption.decryptData(encryptedBackup, masterKey);
      final backupDataMap = json.decode(backupJson) as Map<String, dynamic>;
      final backupData = BackupData.fromJson(backupDataMap);

      // Restore to database
      await _restoreToDatabase(backupData);
    } catch (e) {
      debugPrint('Backup restoration error: $e');
      throw Exception('Failed to restore backup: ${e.toString()}');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> listBackups() async {
    if (!await isSignedIn()) {
      throw Exception('Not signed in to Google Drive');
    }

    try {
      final driveApi = await _getDriveApi();
      final response = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name contains 'creditvault_backup_' and name contains '.cvb'",
        orderBy: 'createdTime desc',
      );

      final backups = <Map<String, dynamic>>[];
      for (final file in response.files ?? []) {
        backups.add({
          'id': file.id,
          'name': file.name,
          'createdTime': file.createdTime?.toIso8601String(),
          'size': file.size,
        });
      }

      return backups;
    } catch (e) {
      debugPrint('Error listing backups: $e');
      throw Exception('Failed to list backups: ${e.toString()}');
    }
  }

  @override
  Future<void> deleteBackup(String fileId) async {
    if (!await isSignedIn()) {
      throw Exception('Not signed in to Google Drive');
    }

    try {
      final driveApi = await _getDriveApi();
      await driveApi.files.delete(fileId);
    } catch (e) {
      debugPrint('Error deleting backup: $e');
      throw Exception('Failed to delete backup: ${e.toString()}');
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

  /// Upload encrypted backup to Google Drive
  Future<void> _uploadToDrive(EncryptedData encryptedBackup) async {
    try {
      final driveApi = await _getDriveApi();

      // Create backup file metadata
      final backupFile = drive.File(
        name: 'creditvault_backup_${DateTime.now().millisecondsSinceEpoch}.cvb',
        parents: ['appDataFolder'],
      );

      // Combine all encrypted data into a single byte array
      final backupBytes = <int>[
        ...encryptedBackup.salt,
        ...encryptedBackup.iv,
        ...encryptedBackup.authTag,
        ...encryptedBackup.data,
      ];

      // Upload to Google Drive
      await driveApi.files.create(
        backupFile,
        uploadMedia: drive.Media(
          Stream.value(backupBytes),
          backupBytes.length,
        ),
      );
    } catch (e) {
      debugPrint('Upload error: $e');
      throw Exception('Failed to upload backup to Google Drive: ${e.toString()}');
    }
  }

  /// Download latest backup from Google Drive
  Future<EncryptedData?> _downloadFromDrive() async {
    try {
      final driveApi = await _getDriveApi();

      // Find the latest backup file
      final response = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name contains 'creditvault_backup_' and name contains '.cvb'",
        orderBy: 'createdTime desc',
      );

      if (response.files == null || response.files!.isEmpty) {
        return null;
      }

      final latestBackup = response.files!.first;
      final fileId = latestBackup.id!;

      // Download the file
      final media = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final bytes = <int>[];
      await for (final chunk in media.stream) {
        bytes.addAll(chunk);
      }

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
      debugPrint('Download error: $e');
      throw Exception('Failed to download backup from Google Drive: ${e.toString()}');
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

  /// Get authenticated Google Drive API client
  Future<drive.DriveApi> _getDriveApi() async {
    final account = _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
    if (account == null) {
      throw Exception('Not signed in to Google Drive');
    }

    final authHeaders = await account.authHeaders;
    final authenticatedClient = GoogleAuthClient(authHeaders);
    return drive.DriveApi(authenticatedClient);
  }
}