import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'key_manager.dart';

@singleton
class SessionKeyManager {
  static const int _sessionTimeoutMinutes = 5;

  Uint8List? _sessionMasterKey;
  Timer? _sessionTimer;
  bool _isSessionActive = false;
  VoidCallback? _onSessionExpired;

  final KeyManager _keyManager;

  SessionKeyManager(this._keyManager);

  /// Start a new session by deriving the master key from PIN
  /// The key is kept in memory only for the session duration
  Future<bool> startSession(String pin) async {
    // Clear any existing session first
    _clearSession();

    // Derive master key (never stored, only kept in memory)
    _sessionMasterKey = await _keyManager.deriveMasterKey(pin);
    if (_sessionMasterKey == null) return false;

    _isSessionActive = true;
    _startSessionTimer();
    return true;
  }

  /// Start a new session with an existing master key (for biometric auth)
  /// The key is kept in memory only for the session duration
  Future<void> startSessionWithKey(Uint8List masterKey) async {
    // Clear any existing session first
    _clearSession();

    // Copy the master key to session memory
    _sessionMasterKey = Uint8List.fromList(masterKey);

    _isSessionActive = true;
    _startSessionTimer();
  }

  /// Get the session key for immediate use in encryption operations
  /// Throws exception if no active session
  Uint8List getSessionKey() {
    if (!_isSessionActive || _sessionMasterKey == null) {
      throw Exception('No active session - authentication required');
    }

    // Reset session timer on key access (keep session alive during use)
    _resetSessionTimer();

    return _sessionMasterKey!;
  }

  /// Check if there's an active session
  bool get isSessionActive => _isSessionActive;

  /// Start the session timeout timer
  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer(
      Duration(minutes: _sessionTimeoutMinutes),
      _onSessionTimeout,
    );
  }

  /// Handle session timeout (different from manual logout)
  void _onSessionTimeout() {
    _isSessionActive = false;
    _sessionTimer?.cancel();

    // Securely wipe the key from memory by overwriting with zeros
    if (_sessionMasterKey != null) {
      _sessionMasterKey!.fillRange(0, _sessionMasterKey!.length, 0);
      _sessionMasterKey = null;
    }

    // Call expiration callback for timeout
    if (_onSessionExpired != null) {
      _onSessionExpired!();
    }
  }

  /// Reset the session timer (extend session)
  void _resetSessionTimer() {
    if (_isSessionActive) {
      _startSessionTimer();
    }
  }

  /// Manually end the session (logout)
  void endSession() {
    _clearSession();
  }

  /// Set callback for when session expires
  void setSessionExpiredCallback(VoidCallback? callback) {
    _onSessionExpired = callback;
  }

  /// Clear session and securely wipe key from memory (for manual logout)
  void _clearSession() {
    _isSessionActive = false;
    _sessionTimer?.cancel();

    // Securely wipe the key from memory by overwriting with zeros
    if (_sessionMasterKey != null) {
      _sessionMasterKey!.fillRange(0, _sessionMasterKey!.length, 0);
      _sessionMasterKey = null;
    }
  }

  /// Extend session time (useful when user is actively using the app)
  void extendSession() {
    if (_isSessionActive) {
      _resetSessionTimer();
    }
  }

  /// Get remaining session time in minutes
  int? getRemainingSessionTime() {
    // This is approximate as we don't track the exact time
    // In a production app, you might want to track the session start time
    return _isSessionActive ? _sessionTimeoutMinutes : null;
  }

  /// Dispose resources
  void dispose() {
    _clearSession();
  }
}