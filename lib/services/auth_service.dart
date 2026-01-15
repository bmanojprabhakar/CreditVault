import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';
import 'key_manager.dart';
import 'session_key_manager.dart';

@singleton
class AuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();
  final KeyManager _keyManager;
  final SessionKeyManager _sessionManager;

  AuthService(this._keyManager, this._sessionManager);

  /// Check if user is currently authenticated (has active session)
  bool get isAuthenticated => _sessionManager.isSessionActive;

  /// Check if biometric authentication is available on device
  Future<bool> isBiometricAvailable() async {
    try {
      final bool isDeviceSupported = await _localAuth.isDeviceSupported();
      final bool canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final List<BiometricType> availableBiometrics = await _localAuth.getAvailableBiometrics();

      // Debug logging - remove in production
      if (kDebugMode) {
        print('Device supported: $isDeviceSupported');
        print('Can check biometrics: $canCheckBiometrics');
        print('Available biometrics: $availableBiometrics');
      }

      return isDeviceSupported && canCheckBiometrics && availableBiometrics.isNotEmpty;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking biometric availability: $e');
      }
      return false;
    }
  }

  /// Authenticate using biometric (Face ID/Touch ID/Fingerprint)
  /// This starts a new session if successful by using a stored biometric token
  Future<bool> authenticateWithBiometric() async {
    try {
      // First check if biometric is available
      final bool isAvailable = await isBiometricAvailable();
      if (!isAvailable) {
        if (kDebugMode) {
          print('Biometric authentication not available');
        }
        return false;
      }

      // Check if biometric token exists
      final bool hasBiometricToken = await _keyManager.hasBiometricToken();
      if (!hasBiometricToken) {
        if (kDebugMode) {
          print('No biometric token found - need to set up biometric auth with PIN first');
        }
        return false;
      }

      final bool authenticated = await _localAuth.authenticate(
        localizedReason: 'Use Face ID or Touch ID to access your credit cards',
        authMessages: const [
          IOSAuthMessages(
            cancelButton: 'Cancel',
            goToSettingsButton: 'Settings',
            goToSettingsDescription: 'Please enable Face ID in Settings to continue.',
            lockOut: 'Face ID has been disabled. Please try again later.',
          ),
          AndroidAuthMessages(
            cancelButton: 'Cancel',
            goToSettingsButton: 'Settings',
            goToSettingsDescription: 'Please enable biometric authentication in Settings.',
            signInTitle: 'Biometric Authentication',
            biometricHint: 'Verify your identity',
          ),
        ],
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          sensitiveTransaction: true,
        ),
      );

      if (kDebugMode) {
        print('Biometric authentication result: $authenticated');
      }

      if (authenticated) {
        // Retrieve the biometric token and start session
        final masterKey = await _keyManager.getMasterKeyFromBiometric();
        if (masterKey != null) {
          await _sessionManager.startSessionWithKey(masterKey);
          return true;
        } else {
          if (kDebugMode) {
            print('Failed to retrieve master key from biometric token');
          }
          return false;
        }
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Biometric authentication error: $e');
      }
      return false;
    }
  }

  /// Authenticate using PIN and start a new session
  /// The PIN is used to derive the master key securely
  Future<bool> authenticateWithPin(String pin) async {
    return await _sessionManager.startSession(pin);
  }

  /// Setup initial PIN for new users
  /// This creates the secure credentials without storing the master key
  Future<void> setupPin(String pin) async {
    await _keyManager.setupUserCredentials(pin);
  }

  /// Enable biometric authentication by storing an encrypted token
  /// This should be called after successful PIN authentication
  Future<bool> enableBiometricAuth(String pin) async {
    try {
      // Verify biometric is available
      final bool isAvailable = await isBiometricAvailable();
      if (!isAvailable) return false;

      // Authenticate with biometric to confirm setup
      final bool authenticated = await _localAuth.authenticate(
        localizedReason: 'Enable biometric authentication for future logins',
        authMessages: const [
          IOSAuthMessages(
            cancelButton: 'Cancel',
            goToSettingsButton: 'Settings',
            goToSettingsDescription: 'Please enable Face ID in Settings to continue.',
            lockOut: 'Face ID has been disabled. Please try again later.',
          ),
        ],
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (authenticated) {
        // Store biometric token using the provided PIN
        await _keyManager.storeBiometricToken(pin);
        return true;
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Enable biometric auth error: $e');
      }
      return false;
    }
  }

  /// Check if biometric authentication is enabled
  Future<bool> isBiometricEnabled() async {
    return await _keyManager.hasBiometricToken();
  }

  /// Disable biometric authentication
  Future<void> disableBiometricAuth() async {
    await _keyManager.clearBiometricToken();
  }

  /// Check if PIN has been set up
  Future<bool> hasPinSet() async {
    return await _keyManager.hasUserCredentials();
  }

  /// Get master key for encryption operations
  /// This should only be called during active operations and the key should not be stored
  Uint8List getMasterKey() {
    if (!_sessionManager.isSessionActive) {
      throw Exception('No active session - authentication required');
    }
    return _sessionManager.getSessionKey();
  }

  /// Extend the current session (reset timeout)
  void extendSession() {
    _sessionManager.extendSession();
  }

  /// Set callback for when session expires due to timeout
  void setSessionExpiredCallback(VoidCallback? callback) {
    _sessionManager.setSessionExpiredCallback(callback);
  }

  /// Manually logout (end session and clear key from memory)
  void logout() {
    _sessionManager.endSession();
  }

  /// Get remaining session time in minutes
  int? getRemainingSessionTime() {
    return _sessionManager.getRemainingSessionTime();
  }

  /// Clear all stored credentials (for reset/uninstall)
  Future<void> clearAllCredentials() async {
    _sessionManager.endSession();
    await _keyManager.clearCredentials();
  }

  /// Dispose resources
  void dispose() {
    _sessionManager.dispose();
  }
}