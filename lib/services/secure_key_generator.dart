import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart' as crypto;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:injectable/injectable.dart';

@singleton
class SecureKeyGenerator {
  static const int _keyVersion = 1;

  String? _cachedDeviceFingerprint;
  String? _cachedAppIdentity;

  /// Generate secure storage key based on device characteristics and app identity
  /// This ensures keys are unique per device/app combination and not predictable
  Future<String> generateStorageKey(String purpose) async {
    final deviceFingerprint = await _getDeviceFingerprint();
    final appIdentity = await _getAppIdentity();

    // Combine multiple entropy sources
    final keyComponents = [
      deviceFingerprint,
      appIdentity,
      purpose,
      _keyVersion.toString(),
    ];

    // Generate deterministic but secure key
    final combinedInput = keyComponents.join('|');
    final hash = crypto.sha256.convert(utf8.encode(combinedInput));

    // Use base64 encoding for secure storage compatibility
    final storageKey = base64Encode(hash.bytes);

    // Return truncated key (first 32 chars) for readability while maintaining security
    return storageKey.substring(0, 32);
  }

  /// Generate multiple related keys for different purposes
  Future<Map<String, String>> generateKeySet() async {
    return {
      'pin_verification': await generateStorageKey('PIN_VERIFICATION_V$_keyVersion'),
      'global_salt': await generateStorageKey('GLOBAL_SALT_V$_keyVersion'),
      'session_token': await generateStorageKey('SESSION_TOKEN_V$_keyVersion'),
      'biometric_token': await generateStorageKey('BIOMETRIC_TOKEN_V$_keyVersion'),
      'biometric_salt': await generateStorageKey('BIOMETRIC_SALT_V$_keyVersion'),
      'biometric_iv': await generateStorageKey('BIOMETRIC_IV_V$_keyVersion'),
    };
  }

  /// Get device-specific fingerprint for key generation
  Future<String> _getDeviceFingerprint() async {
    if (_cachedDeviceFingerprint != null) {
      return _cachedDeviceFingerprint!;
    }

    final deviceInfo = DeviceInfoPlugin();
    String fingerprint;

    if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      fingerprint = _generateIOSFingerprint(iosInfo);
    } else if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      fingerprint = _generateAndroidFingerprint(androidInfo);
    } else {
      // Fallback for other platforms
      fingerprint = 'GENERIC_DEVICE_FINGERPRINT';
    }

    _cachedDeviceFingerprint = fingerprint;
    return fingerprint;
  }

  /// Generate app-specific identity for key generation
  Future<String> _getAppIdentity() async {
    if (_cachedAppIdentity != null) {
      return _cachedAppIdentity!;
    }

    final packageInfo = await PackageInfo.fromPlatform();

    // Combine multiple app characteristics
    final identity = [
      packageInfo.packageName,
      packageInfo.version,
      packageInfo.buildNumber,
    ].join('.');

    _cachedAppIdentity = identity;
    return identity;
  }

  /// Generate iOS-specific device fingerprint
  String _generateIOSFingerprint(IosDeviceInfo iosInfo) {
    return [
      iosInfo.identifierForVendor ?? 'UNKNOWN_VENDOR',
      iosInfo.model,
      iosInfo.systemVersion,
    ].join('_');
  }

  /// Generate Android-specific device fingerprint
  String _generateAndroidFingerprint(AndroidDeviceInfo androidInfo) {
    return [
      androidInfo.id,
      androidInfo.model,
      androidInfo.version.release,
    ].join('_');
  }

  /// Generate obfuscated key for specific context
  String generateContextKey(String context, String suffix) {
    final input = '${context}_${suffix}_V$_keyVersion';
    final hash = crypto.sha256.convert(utf8.encode(input));
    return base64Encode(hash.bytes).substring(0, 24);
  }

  /// Generate time-based rotating key (for additional security)
  String generateTimeBasedKey(String purpose, {Duration rotation = const Duration(days: 30)}) {
    final now = DateTime.now();
    final rotationPeriod = (now.millisecondsSinceEpoch / rotation.inMilliseconds).floor();

    final input = '${purpose}_${rotationPeriod}_V$_keyVersion';
    final hash = crypto.sha256.convert(utf8.encode(input));
    return base64Encode(hash.bytes).substring(0, 32);
  }

  /// Clear cached values (for testing or reset)
  void clearCache() {
    _cachedDeviceFingerprint = null;
    _cachedAppIdentity = null;
  }
}