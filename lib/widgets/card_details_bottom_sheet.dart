import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/credit_card.dart';
import '../theme/app_theme.dart';

class CardDetailsBottomSheet extends StatefulWidget {
  final CreditCard card;

  const CardDetailsBottomSheet({
    super.key,
    required this.card,
  });

  @override
  State<CardDetailsBottomSheet> createState() => _CardDetailsBottomSheetState();
}

class _CardDetailsBottomSheetState extends State<CardDetailsBottomSheet>
    with TickerProviderStateMixin {
  bool _showSensitiveInfo = false;
  bool _showCopyAlert = false;
  bool _showWarningAlert = false;
  late AnimationController _alertController;
  late AnimationController _warningController;
  late Animation<double> _alertOpacity;
  late Animation<double> _warningOpacity;

  @override
  void initState() {
    super.initState();
    _alertController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _warningController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _alertOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _alertController, curve: Curves.easeInOut),
    );
    _warningOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _warningController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _alertController.dispose();
    _warningController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        color: Colors.transparent,
        child: Stack(
          children: [
            DraggableScrollableSheet(
              initialChildSize: 0.5,
              minChildSize: 0.3,
              maxChildSize: 0.7,
              builder: (context, scrollController) {
                return GestureDetector(
                  onTap: () {}, // Prevent dismiss when tapping on content
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppTheme.backgroundDark,
                          AppTheme.backgroundDark.withValues(alpha: 0.95),
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildHandle(),
                        _buildHeader(),
                        Expanded(
                          child: SingleChildScrollView(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _buildContent(),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (_showCopyAlert) _buildCopyAlert(),
            if (_showWarningAlert) _buildWarningAlert(),
          ],
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.only(top: 12, bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Card Details',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _showSensitiveInfo = !_showSensitiveInfo;
              });
            },
            icon: Icon(
              _showSensitiveInfo ? Icons.visibility_off : Icons.visibility,
              color: Colors.white.withValues(alpha: 0.8),
            ),
            tooltip: _showSensitiveInfo ? 'Hide details' : 'Show details',
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        _buildDetailField(
          'Card Number',
          _showSensitiveInfo
              ? widget.card.formattedCardNumber
              : widget.card.maskedCardNumber,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDetailField('Expiry', widget.card.expiryDate),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDetailField(
                'CVV',
                _showSensitiveInfo ? (widget.card.cvv ?? 'Not provided') : '•••',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildDetailField('Name', widget.card.cardHolderName),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildDetailField(String label, String value) {
    return GestureDetector(
      onTap: () => _copyToClipboard(label, value),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                          fontFamily: label == 'Card Number' || label == 'CVV'
                              ? 'monospace'
                              : null,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _copyToClipboard(String label, String value) {
    if (!_showSensitiveInfo && (label.contains('Card Number') || label.contains('CVV'))) {
      _showSecurityWarning();
      return;
    }

    Clipboard.setData(ClipboardData(text: value));
    _showCopySuccessAlert();
  }

  void _showCopySuccessAlert() {
    setState(() {
      _showCopyAlert = true;
    });

    _alertController.forward();

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _alertController.reverse().then((_) {
          if (mounted) {
            setState(() {
              _showCopyAlert = false;
            });
          }
        });
      }
    });
  }

  Widget _buildCopyAlert() {
    return Positioned(
      top: 60,
      left: 20,
      right: 20,
      child: FadeTransition(
        opacity: _alertOpacity,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Copied to clipboard',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSecurityWarning() {
    setState(() {
      _showWarningAlert = true;
    });

    _warningController.forward();

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _warningController.reverse().then((_) {
          if (mounted) {
            setState(() {
              _showWarningAlert = false;
            });
          }
        });
      }
    });
  }

  Widget _buildWarningAlert() {
    return Positioned(
      top: 60,
      left: 20,
      right: 20,
      child: FadeTransition(
        opacity: _warningOpacity,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.warning,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            children: [
              Icon(
                Icons.warning_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Toggle visibility to copy sensitive data',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}