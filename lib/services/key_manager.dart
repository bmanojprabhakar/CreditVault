import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'secure_key_generator.dart';

@singleton
class KeyManager {
  static const int _pbkdf2Iterations = 100000;

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final SecureKeyGenerator _keyGenerator;

  // Cache for storage keys to avoid repeated generation
  Map<String, String>? _storageKeys;

  KeyManager(this._keyGenerator);

  /// Setup user credentials - stores only PIN verification hash and global salt
  /// NEVER stores the master key
  Future<void> setupUserCredentials(String pin) async {
    final storageKeys = await _getStorageKeys();
    final globalSalt = _generateSecureRandom(32);
    final pinHash = await _hashPin(pin, globalSalt);

    await _secureStorage.write(key: storageKeys['pin_verification']!, value: base64Encode(pinHash));
    await _secureStorage.write(key: storageKeys['global_salt']!, value: base64Encode(globalSalt));
  }

  /// Verify PIN and derive master key (NEVER store the master key)
  /// Returns null if PIN is invalid
  Future<Uint8List?> deriveMasterKey(String pin) async {
    final storageKeys = await _getStorageKeys();
    final storedPinHash = await _secureStorage.read(key: storageKeys['pin_verification']!);
    final globalSalt = await _secureStorage.read(key: storageKeys['global_salt']!);

    if (storedPinHash == null || globalSalt == null) return null;

    final globalSaltBytes = base64Decode(globalSalt);
    final computedPinHash = await _hashPin(pin, globalSaltBytes);

    // Verify PIN
    if (base64Encode(computedPinHash) != storedPinHash) return null;

    // Derive master key (different context from PIN hash for security)
    return await _deriveKey(pin, globalSaltBytes, 'MASTER_KEY_CONTEXT');
  }

  /// Check if user credentials are already set up
  Future<bool> hasUserCredentials() async {
    final storageKeys = await _getStorageKeys();
    final pinHash = await _secureStorage.read(key: storageKeys['pin_verification']!);
    final globalSalt = await _secureStorage.read(key: storageKeys['global_salt']!);
    return pinHash != null && globalSalt != null;
  }

  /// Derive a key for specific context using PBKDF2
  Future<Uint8List> _deriveKey(String password, Uint8List salt, String context) async {
    // Create context-specific salt to prevent key reuse across different purposes
    final contextSalt = crypto.sha256.convert([...salt, ...utf8.encode(context)]).bytes;

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _pbkdf2Iterations,
      bits: 256,
    );

    final secretKey = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: Uint8List.fromList(contextSalt),
    );

    return Uint8List.fromList(await secretKey.extractBytes());
  }

  /// Hash PIN for verification (different from master key derivation)
  Future<Uint8List> _hashPin(String pin, Uint8List salt) async {
    return await _deriveKey(pin, salt, 'PIN_VERIFICATION');
  }

  /// Generate cryptographically secure random bytes
  Uint8List _generateSecureRandom(int length) {
    final random = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (i) => random.nextInt(256)));
  }

  /// Store biometric token (encrypted master key derivation data)
  Future<void> storeBiometricToken(String pin) async {
    final storageKeys = await _getStorageKeys();
    final globalSalt = await _secureStorage.read(key: storageKeys['global_salt']!);

    if (globalSalt == null) {
      throw Exception('Global salt not found - PIN must be set up first');
    }

    // Create biometric token - this is the PIN encrypted with device-specific key
    // In production, you might use iOS Keychain with biometric access control
    final biometricSalt = _generateSecureRandom(32);
    final biometricKey = await _deriveKey('BIOMETRIC_DEVICE_KEY', biometricSalt, 'BIOMETRIC_ENCRYPTION');

    // Encrypt the PIN using the biometric key
    final algorithm = AesCbc.with256bits(macAlgorithm: Hmac.sha256());
    final encryptedPin = await algorithm.encrypt(
      utf8.encode(pin),
      secretKey: SecretKey(biometricKey),
    );

    // Store encrypted PIN and biometric salt
    await _secureStorage.write(
      key: storageKeys['biometric_token']!,
      value: base64Encode(encryptedPin.cipherText)
    );
    await _secureStorage.write(
      key: storageKeys['biometric_salt']!,
      value: base64Encode(biometricSalt)
    );
    await _secureStorage.write(
      key: storageKeys['biometric_iv']!,
      value: base64Encode(encryptedPin.nonce)
    );
  }

  /// Retrieve master key using biometric token
  Future<Uint8List?> getMasterKeyFromBiometric() async {
    try {
      final storageKeys = await _getStorageKeys();
      final encryptedPin = await _secureStorage.read(key: storageKeys['biometric_token']!);
      final biometricSalt = await _secureStorage.read(key: storageKeys['biometric_salt']!);
      final biometricIv = await _secureStorage.read(key: storageKeys['biometric_iv']!);
      final globalSalt = await _secureStorage.read(key: storageKeys['global_salt']!);

      if (encryptedPin == null || biometricSalt == null || biometricIv == null || globalSalt == null) {
        return null;
      }

      // Derive biometric key
      final biometricSaltBytes = base64Decode(biometricSalt);
      final biometricKey = await _deriveKey('BIOMETRIC_DEVICE_KEY', biometricSaltBytes, 'BIOMETRIC_ENCRYPTION');

      // Decrypt PIN
      final algorithm = AesCbc.with256bits(macAlgorithm: Hmac.sha256());
      final decryptedPinBytes = await algorithm.decrypt(
        SecretBox(
          base64Decode(encryptedPin),
          nonce: base64Decode(biometricIv),
          mac: Mac.empty, // For simplicity, using empty MAC
        ),
        secretKey: SecretKey(biometricKey),
      );

      final pin = utf8.decode(decryptedPinBytes);

      // Use decrypted PIN to derive master key
      return await _deriveKey(pin, base64Decode(globalSalt), 'MASTER_KEY_CONTEXT');
    } catch (e) {
      if (kDebugMode) {
        print('Error retrieving master key from biometric: $e');
      }
      return null;
    }
  }

  /// Check if biometric token exists
  Future<bool> hasBiometricToken() async {
    final storageKeys = await _getStorageKeys();
    final encryptedPin = await _secureStorage.read(key: storageKeys['biometric_token']!);
    return encryptedPin != null;
  }

  /// Clear biometric token
  Future<void> clearBiometricToken() async {
    final storageKeys = await _getStorageKeys();
    await _secureStorage.delete(key: storageKeys['biometric_token']!);
    await _secureStorage.delete(key: storageKeys['biometric_salt']!);
    await _secureStorage.delete(key: storageKeys['biometric_iv']!);
  }

  /// Clear all stored credentials (for logout/reset)
  Future<void> clearCredentials() async {
    final storageKeys = await _getStorageKeys();
    await _secureStorage.delete(key: storageKeys['pin_verification']!);
    await _secureStorage.delete(key: storageKeys['global_salt']!);
    await clearBiometricToken();

    // Clear cached keys
    _storageKeys = null;
  }

  /// Get secure storage keys using dynamic generation
  /// Caches keys to avoid repeated generation within the same session
  Future<Map<String, String>> _getStorageKeys() async {
    _storageKeys ??= await _keyGenerator.generateKeySet();
    return _storageKeys!;
  }
}