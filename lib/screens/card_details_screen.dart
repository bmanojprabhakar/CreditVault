import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../models/credit_card.dart';
import '../theme/app_theme.dart';
import '../widgets/credit_card_widget.dart';
import '../widgets/glass_container.dart';

class CardDetailsScreen extends StatefulWidget {
  final CreditCard card;

  const CardDetailsScreen({
    super.key,
    required this.card,
  });

  @override
  State<CardDetailsScreen> createState() => _CardDetailsScreenState();
}

class _CardDetailsScreenState extends State<CardDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  bool _showSensitiveInfo = false;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideController.forward();
    _fadeController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha:0.5),
        body: GestureDetector(
          onTap: () {}, // Prevent dismissal when tapping on content
          child: Center(
            child: SlideTransition(
              position: _slideAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  margin: const EdgeInsets.all(20),
                  child: Material(
                    color: Colors.transparent,
                    child: GlassContainer(
                      padding: const EdgeInsets.all(24),
                      borderRadius: BorderRadius.circular(24),
                      blurAmount: 15,
                      opacity: 0.15,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 24),
                          _buildCardDisplay(),
                          const SizedBox(height: 32),
                          _buildCardDetails(),
                          const SizedBox(height: 24),
                          _buildActionButtons(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Card Details',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
        ),
        Row(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  _showSensitiveInfo = !_showSensitiveInfo;
                });
              },
              icon: Icon(
                _showSensitiveInfo ? Icons.visibility_off : Icons.visibility,
                color: Colors.white,
              ),
              tooltip: _showSensitiveInfo ? 'Hide details' : 'Show details',
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCardDisplay() {
    return AnimationLimiter(
      child: AnimationConfiguration.staggeredList(
        position: 0,
        duration: const Duration(milliseconds: 800),
        child: SlideAnimation(
          verticalOffset: 30.0,
          child: FadeInAnimation(
            child: CreditCardWidget(
              card: widget.card,
              showFullNumber: _showSensitiveInfo,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardDetails() {
    return AnimationLimiter(
      child: Column(
        children: AnimationConfiguration.toStaggeredList(
          duration: const Duration(milliseconds: 600),
          childAnimationBuilder: (widget) => SlideAnimation(
            horizontalOffset: 50.0,
            child: FadeInAnimation(child: widget),
          ),
          children: [
            _buildDetailRow('Card Number', _getCardNumberDisplay()),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildDetailRow('Expiry Date', widget.card.expiryDate),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildDetailRow('CVV', _getCVVDisplay()),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Cardholder Name', widget.card.cardHolderName),
            const SizedBox(height: 16),
            _buildDetailRow('Bank', widget.card.bankName),
            const SizedBox(height: 16),
            _buildDetailRow('Card Type', widget.card.cardTypeText),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha:0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha:0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha:0.7),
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
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              IconButton(
                onPressed: () => _copyToClipboard(label, value),
                icon: const Icon(
                  Icons.copy,
                  size: 16,
                  color: Colors.white54,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement edit functionality
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha:0.3)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: const Text('Edit Card'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement set as default functionality
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text(
              widget.card.isDefault ? 'Default Card' : 'Set as Default',
            ),
          ),
        ),
      ],
    );
  }

  String _getCardNumberDisplay() {
    if (_showSensitiveInfo) {
      return widget.card.formattedCardNumber;
    } else {
      return widget.card.maskedCardNumber;
    }
  }

  String _getCVVDisplay() {
    if (_showSensitiveInfo) {
      return widget.card.cvv ?? 'Not provided';
    } else {
      return '•••';
    }
  }

  void _copyToClipboard(String label, String value) {
    if (!_showSensitiveInfo && (label.contains('Card Number') || label.contains('CVV'))) {
      _showSecurityWarning();
      return;
    }

    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showSecurityWarning() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Show sensitive info first to copy'),
        backgroundColor: AppTheme.warning,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}