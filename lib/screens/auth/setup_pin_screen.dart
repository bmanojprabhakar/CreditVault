import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../injection.dart';
import '../../services/auth_service.dart';
import '../../utils/device_utils.dart';
import '../home_screen.dart';

class SetupPinScreen extends StatefulWidget {
  const SetupPinScreen({super.key});

  @override
  State<SetupPinScreen> createState() => _SetupPinScreenState();
}

class _SetupPinScreenState extends State<SetupPinScreen> {
  final AuthService _authService = sl<AuthService>();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();
  final List<TextEditingController> _pinControllers = List.generate(6, (index) => TextEditingController());
  final List<FocusNode> _pinFocusNodes = List.generate(6, (index) => FocusNode());
  final List<TextEditingController> _confirmPinControllers = List.generate(6, (index) => TextEditingController());
  final List<FocusNode> _confirmPinFocusNodes = List.generate(6, (index) => FocusNode());
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.height < 700;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isSmallScreen ? 16.0 : 24.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: screenSize.height - MediaQuery.of(context).viewPadding.top - MediaQuery.of(context).viewPadding.bottom - (isSmallScreen ? 32.0 : 48.0),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
              Icon(
                FontAwesomeIcons.lock,
                size: isSmallScreen ? 60 : 80,
                color: Colors.blue,
              ),
              SizedBox(height: isSmallScreen ? 20 : 32),
              Text(
                'Setup Security PIN',
                style: TextStyle(fontSize: isSmallScreen ? 24 : 28, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: isSmallScreen ? 12 : 16),
              Text(
                'Create a 6-digit PIN to protect your credit cards',
                style: TextStyle(fontSize: isSmallScreen ? 14 : 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: isSmallScreen ? 32 : 48),

              // PIN Input
              const Text(
                'Enter your 6-digit PIN',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              _buildPinInputBoxes(_pinControllers, _pinFocusNodes, true),

              SizedBox(height: isSmallScreen ? 24 : 32),

              // Confirm PIN Input
              Text(
                'Confirm your PIN',
                style: TextStyle(fontSize: isSmallScreen ? 14 : 16, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: isSmallScreen ? 12 : 16),
              _buildPinInputBoxes(_confirmPinControllers, _confirmPinFocusNodes, false),

              const SizedBox(height: 24),

              // Setup PIN Button
              ElevatedButton(
                onPressed: _setupPin,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Setup PIN'),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _setupPin() async {
    final pin = _pinControllers.map((controller) => controller.text).join();
    final confirmPin = _confirmPinControllers.map((controller) => controller.text).join();

    if (pin.length != 6) {
      _showError('Please enter a 6-digit PIN');
      return;
    }

    if (confirmPin.length != 6) {
      _showError('Please confirm your 6-digit PIN');
      return;
    }

    if (pin != confirmPin) {
      _showError('PINs do not match');
      _clearPinFields();
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.setupPin(pin);

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      _showError('Failed to setup PIN: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildPinInputBoxes(List<TextEditingController> controllers, List<FocusNode> focusNodes, bool isFirstSet) {
    final dimensions = DeviceUtils.getPinBoxDimensions(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (index) {
        return Container(
          margin: EdgeInsets.symmetric(horizontal: dimensions['spacing']!),
          width: dimensions['width']!,
          height: dimensions['height']!,
          child: TextField(
            controller: controllers[index],
            focusNode: focusNodes[index],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 1,
            style: TextStyle(
              fontSize: DeviceUtils.getResponsiveFontSize(context, DeviceUtils.isSmallScreen(context) ? 20 : 24),
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              counterText: '',
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blue, width: 2),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blue, width: 3),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 2),
              ),
            ),
            onChanged: (value) {
              if (value.isNotEmpty && index < 5) {
                focusNodes[index + 1].requestFocus();
              } else if (value.isEmpty && index > 0) {
                focusNodes[index - 1].requestFocus();
              }

              // If this is the second set (confirm PIN) and we've filled all boxes, auto-submit
              if (!isFirstSet && index == 5 && value.isNotEmpty) {
                final confirmPin = controllers.map((controller) => controller.text).join();
                if (confirmPin.length == 6) {
                  _setupPin();
                }
              }

              // If this is the first set and all boxes are filled, focus on confirm PIN
              if (isFirstSet && index == 5 && value.isNotEmpty) {
                final pin = controllers.map((controller) => controller.text).join();
                if (pin.length == 6) {
                  _confirmPinFocusNodes[0].requestFocus();
                }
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
    for (final controller in _confirmPinControllers) {
      controller.clear();
    }
    _pinFocusNodes[0].requestFocus();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    for (final controller in _pinControllers) {
      controller.dispose();
    }
    for (final focusNode in _pinFocusNodes) {
      focusNode.dispose();
    }
    for (final controller in _confirmPinControllers) {
      controller.dispose();
    }
    for (final focusNode in _confirmPinFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }
}