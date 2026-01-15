import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../injection.dart';
import '../../services/auth_service.dart';
import '../../utils/ios_config.dart';
import '../../utils/device_utils.dart';
import '../home_screen.dart';
import 'dart:io';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final AuthService _authService = sl<AuthService>();
  final TextEditingController _pinController = TextEditingController();
  final List<TextEditingController> _pinControllers = List.generate(6, (index) => TextEditingController());
  final List<FocusNode> _pinFocusNodes = List.generate(6, (index) => FocusNode());
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = DeviceUtils.isSmallScreen(context);
    final contentHeight = DeviceUtils.getContentHeight(context);
    final responsivePadding = DeviceUtils.getResponsivePadding(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: responsivePadding,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: contentHeight - responsivePadding.vertical,
            ),
            child: IntrinsicHeight(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                Icon(
                  FontAwesomeIcons.creditCard,
                  size: DeviceUtils.getIconSize(context, isSmallScreen ? 60 : 80),
                  color: Colors.blue,
                ),
                SizedBox(height: DeviceUtils.getResponsiveSpacing(context, isSmallScreen ? 20 : 32)),
                Text(
                  'CreditVault',
                  style: TextStyle(
                    fontSize: DeviceUtils.getResponsiveFontSize(context, isSmallScreen ? 28 : 32),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: DeviceUtils.getResponsiveSpacing(context, isSmallScreen ? 12 : 16)),
                Text(
                  'Secure access to your credit cards',
                  style: TextStyle(
                    fontSize: DeviceUtils.getResponsiveFontSize(context, isSmallScreen ? 14 : 16),
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: DeviceUtils.getResponsiveSpacing(context, isSmallScreen ? 32 : 48)),

              // Biometric Authentication Button
              FutureBuilder<bool>(
                future: _authService.isBiometricAvailable(),
                builder: (context, snapshot) {
                  if (snapshot.data == true) {
                    return Column(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _authenticateWithBiometric,
                          icon: Icon(
                            FontAwesomeIcons.fingerprint,
                            size: DeviceUtils.getIconSize(context, 18),
                          ),
                          label: Text(
                            'Use Biometric',
                            style: TextStyle(
                              fontSize: DeviceUtils.getResponsiveFontSize(context, 16),
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size(double.infinity, DeviceUtils.getResponsiveSize(context, 50)),
                            padding: DeviceUtils.getResponsivePadding(context, base: 12),
                          ),
                        ),
                        SizedBox(height: DeviceUtils.getResponsiveSpacing(context, 16)),
                        Text(
                          'OR',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: DeviceUtils.getResponsiveFontSize(context, 14),
                          ),
                        ),
                        SizedBox(height: DeviceUtils.getResponsiveSpacing(context, 16)),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),

              // PIN Input - 6 individual boxes
              Text(
                'Enter your 6-digit PIN',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: DeviceUtils.getResponsiveFontSize(context, 16),
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: DeviceUtils.getResponsiveSpacing(context, 16)),
              _buildPinInputBoxes(),

              SizedBox(height: DeviceUtils.getResponsiveSpacing(context, 16)),

              // PIN Authentication Button
              ElevatedButton(
                onPressed: _authenticateWithPin,
                style: ElevatedButton.styleFrom(
                  minimumSize: Size(double.infinity, DeviceUtils.getResponsiveSize(context, 50)),
                  padding: DeviceUtils.getResponsivePadding(context, base: 12),
                ),
                child: _isLoading
                    ? SizedBox(
                        width: DeviceUtils.getResponsiveSize(context, 20),
                        height: DeviceUtils.getResponsiveSize(context, 20),
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        'Unlock with PIN',
                        style: TextStyle(
                          fontSize: DeviceUtils.getResponsiveFontSize(context, 16),
                        ),
                      ),
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _authenticateWithBiometric() async {
    setState(() => _isLoading = true);

    try {
      final authenticated = await _authService.authenticateWithBiometric();

      setState(() => _isLoading = false);

      if (authenticated) {
        _navigateToHome();
      } else {
        _showError('Biometric authentication failed. Please try using your PIN.');
      }
    } catch (e) {
      setState(() => _isLoading = false);

      // Provide more specific error messages
      String errorMessage = 'Biometric authentication failed.';
      if (e.toString().contains('NotAvailable')) {
        errorMessage = 'Biometric authentication is not available on this device.';
      } else if (e.toString().contains('NotEnrolled')) {
        errorMessage = 'No biometric credentials are enrolled. Please set up Face ID in Settings.';
      } else if (e.toString().contains('LockedOut')) {
        errorMessage = 'Biometric authentication is temporarily locked. Please try again later.';
      } else if (e.toString().contains('PermanentlyLockedOut')) {
        errorMessage = 'Biometric authentication is disabled. Please use your PIN.';
      }

      _showError(errorMessage);
    }
  }

  Future<void> _authenticateWithPin() async {
    final pin = _pinControllers.map((controller) => controller.text).join();
    if (pin.length != 6) return;

    setState(() => _isLoading = true);

    final authenticated = await _authService.authenticateWithPin(pin);

    setState(() => _isLoading = false);

    if (authenticated) {
      // Show biometric enable dialog if available and not already enabled
      await _showEnableBiometricDialog();
      _navigateToHome();
    } else {
      _showError('Invalid PIN');
      _clearPinFields();
    }
  }

  Widget _buildPinInputBoxes() {
    final dimensions = DeviceUtils.getPinBoxDimensions(context);
    final isSmallScreen = DeviceUtils.isSmallScreen(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (index) {
        return Container(
          margin: EdgeInsets.symmetric(horizontal: dimensions['spacing']!),
          width: dimensions['width']!,
          height: dimensions['height']!,
          child: TextField(
            controller: _pinControllers[index],
            focusNode: _pinFocusNodes[index],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 1,
            style: TextStyle(
              fontSize: DeviceUtils.getResponsiveFontSize(context, isSmallScreen ? 20 : 24),
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            decoration: InputDecoration(
              counterText: '',
              fillColor: Colors.white.withValues(alpha: 0.1),
              filled: true,
              contentPadding: EdgeInsets.zero,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(DeviceUtils.getResponsiveSize(context, 12)),
                borderSide: BorderSide(
                  color: Colors.blue,
                  width: DeviceUtils.getResponsiveSize(context, 2),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(DeviceUtils.getResponsiveSize(context, 12)),
                borderSide: BorderSide(
                  color: Colors.blue,
                  width: DeviceUtils.getResponsiveSize(context, 3),
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(DeviceUtils.getResponsiveSize(context, 12)),
                borderSide: BorderSide(
                  color: Colors.red,
                  width: DeviceUtils.getResponsiveSize(context, 2),
                ),
              ),
            ),
            onChanged: (value) {
              // Configure secure input for iOS
              if (Platform.isIOS && value.isNotEmpty) {
                IOSConfig.configureSecureInput();
              }

              if (value.isNotEmpty && index < 5) {
                _pinFocusNodes[index + 1].requestFocus();
              } else if (value.isEmpty && index > 0) {
                _pinFocusNodes[index - 1].requestFocus();
              }

              // Check if all fields are filled and auto-submit
              if (index == 5 && value.isNotEmpty) {
                final pin = _pinControllers.map((controller) => controller.text).join();
                if (pin.length == 6) {
                  _authenticateWithPin();
                }
              }
            },
            onSubmitted: (value) {
              if (index == 5) {
                _authenticateWithPin();
              }
            },
          ),
        );
      }),
    );
  }

  void _clearPinFields() {
    for (final controller in _pinControllers) {
      controller.clear();
    }
    _pinFocusNodes[0].requestFocus();
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  /// Show dialog to enable biometric authentication after successful PIN login
  Future<void> _showEnableBiometricDialog() async {
    final canUseBiometric = await _authService.isBiometricAvailable();
    final isAlreadyEnabled = await _authService.isBiometricEnabled();

    if (!canUseBiometric || isAlreadyEnabled) return;

    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Enable Biometric Login?',
            style: TextStyle(
              fontSize: DeviceUtils.getResponsiveFontSize(context, 18),
            ),
          ),
          content: Text(
            'Would you like to use Face ID or Touch ID for faster login next time?',
            style: TextStyle(
              fontSize: DeviceUtils.getResponsiveFontSize(context, 16),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Skip',
                style: TextStyle(
                  fontSize: DeviceUtils.getResponsiveFontSize(context, 16),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _enableBiometric();
              },
              child: Text(
                'Enable',
                style: TextStyle(
                  fontSize: DeviceUtils.getResponsiveFontSize(context, 16),
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  /// Enable biometric authentication with current PIN
  Future<void> _enableBiometric() async {
    try {
      final pin = _pinControllers.map((controller) => controller.text).join();
      final success = await _authService.enableBiometricAuth(pin);

      if (success) {
        _showError('Biometric authentication enabled successfully!');
      } else {
        _showError('Failed to enable biometric authentication.');
      }
    } catch (e) {
      _showError('Error enabling biometric authentication: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _pinController.dispose();
    for (final controller in _pinControllers) {
      controller.dispose();
    }
    for (final focusNode in _pinFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }
}