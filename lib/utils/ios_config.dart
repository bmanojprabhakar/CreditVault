import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

class IOSConfig {

  /// Configure iOS-specific settings to reduce console warnings
  static Future<void> configureIOSSettings() async {
    if (!Platform.isIOS) return;

    try {
      // Configure accessibility settings
      await _configureAccessibility();

      // Configure keyboard and input settings
      await _configureInputSystem();

      // Configure UI behavior
      await _configureUIBehavior();

    } catch (e) {
      if (kDebugMode) {
        print('iOS configuration error: $e');
      }
    }
  }

  static Future<void> _configureAccessibility() async {
    try {
      // Reduce accessibility lookup warnings
      await SystemChannels.accessibility.send({
        'type': 'announce',
        'data': {
          'message': '',
          'assertiveness': 0, // ACCESSIBILITY_ANNOUNCEMENT_PRIORITY_LOW
        }
      });
    } catch (e) {
      if (kDebugMode) {
        print('Accessibility configuration error: $e');
      }
    }
  }

  static Future<void> _configureInputSystem() async {
    try {
      // Configure text input to reduce RTI warnings
      await SystemChannels.textInput.invokeMethod('TextInput.setInputType', {
        'inputType': {
          'name': 'TextInputType.number',
          'signed': false,
          'decimal': false,
        },
        'inputAction': 'TextInputAction.done',
      });
    } catch (e) {
      if (kDebugMode) {
        print('Input system configuration error: $e');
      }
    }
  }

  static Future<void> _configureUIBehavior() async {
    try {
      // Configure platform behaviors to reduce warnings
      await SystemChannels.platform.invokeMethod('SystemChrome.setSystemUIOverlayStyle', {
        'statusBarColor': 0x00000000, // Transparent
        'statusBarIconBrightness': 'Brightness.light',
        'systemNavigationBarColor': 0x00000000, // Transparent
        'systemNavigationBarIconBrightness': 'Brightness.light',
      });
    } catch (e) {
      if (kDebugMode) {
        print('UI behavior configuration error: $e');
      }
    }
  }

  /// Handle keyboard visibility changes
  static void handleKeyboardVisibility(bool isVisible) {
    if (!Platform.isIOS) return;

    try {
      if (isVisible) {
        // Keyboard is showing - adjust UI if needed
        SystemChannels.textInput.invokeMethod('TextInput.show');
      } else {
        // Keyboard is hiding - clean up
        SystemChannels.textInput.invokeMethod('TextInput.hide');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Keyboard visibility handling error: $e');
      }
    }
  }

  /// Configure secure text entry for PIN fields
  static Future<void> configureSecureInput() async {
    if (!Platform.isIOS) return;

    try {
      await SystemChannels.textInput.invokeMethod('TextInput.setSecureTextEntry', true);
    } catch (e) {
      if (kDebugMode) {
        print('Secure input configuration error: $e');
      }
    }
  }
}