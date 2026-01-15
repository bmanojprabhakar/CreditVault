import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../models/credit_card.dart';
import '../theme/app_theme.dart';

enum ExpiryStatus {
  valid,
  expiringThisMonth,
  expired,
}

class CreditCardWidget extends StatelessWidget {
  final CreditCard card;
  final bool showFullNumber;
  final VoidCallback? onTap;
  final bool isCompact;

  const CreditCardWidget({
    super.key,
    required this.card,
    this.showFullNumber = false,
    this.onTap,
    this.isCompact = false,
  });

  ExpiryStatus _getExpiryStatus() {
    final now = DateTime.now();
    final expiryParts = card.expiryDate.split('/');
    if (expiryParts.length != 2) return ExpiryStatus.valid;

    final month = int.tryParse(expiryParts[0]);
    final year = int.tryParse(expiryParts[1]);
    if (month == null || year == null) return ExpiryStatus.valid;

    // Handle 2-digit year (e.g., "25" means "2025")
    final fullYear = year < 100 ? 2000 + year : year;
    final expiryDate = DateTime(fullYear, month + 1, 0); // Last day of expiry month

    if (expiryDate.isBefore(now)) {
      return ExpiryStatus.expired;
    } else if (expiryDate.year == now.year && expiryDate.month == now.month) {
      return ExpiryStatus.expiringThisMonth;
    } else {
      return ExpiryStatus.valid;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expiryStatus = _getExpiryStatus();

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            height: isCompact ? 180 : 200,
            decoration: AppTheme.cardGradientDecoration(card.cardType),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row with bank name and card type icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        card.bankName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      _buildCardTypeIcon(),
                    ],
                  ),

                  const Spacer(),

                  // Card number
                  Text(
                    showFullNumber ? card.formattedCardNumber : card.maskedCardNumber,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.0,
                        ),
                  ),

                  const SizedBox(height: 16),

                  // Bottom row with cardholder name and expiry
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CARDHOLDER',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 10,
                                    letterSpacing: 1.0,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              card.cardHolderName.toUpperCase(),
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'EXPIRES',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 10,
                                  letterSpacing: 1.0,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            card.expiryDate,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Expiry status indicator
          if (expiryStatus != ExpiryStatus.valid)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: expiryStatus == ExpiryStatus.expired
                      ? Colors.red.withValues(alpha: 0.9)
                      : Colors.orange.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  expiryStatus == ExpiryStatus.expired
                      ? 'EXPIRED'
                      : 'EXPIRES THIS MONTH',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardTypeIcon() {
    IconData iconData;
    Color iconColor = Colors.white;

    switch (card.cardType) {
      case CardType.visa:
        iconData = FontAwesomeIcons.ccVisa;
        break;
      case CardType.mastercard:
        iconData = FontAwesomeIcons.ccMastercard;
        break;
      case CardType.americanExpress:
        iconData = FontAwesomeIcons.ccAmex;
        break;
      case CardType.discover:
        iconData = FontAwesomeIcons.ccDiscover;
        break;
      case CardType.dinersClub:
        iconData = FontAwesomeIcons.ccDinersClub;
        break;
      default:
        iconData = Icons.credit_card;
    }

    return Icon(
      iconData,
      size: 40,
      color: iconColor,
    );
  }
}

class CardListTile extends StatelessWidget {
  final CreditCard card;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isDraggable;

  const CardListTile({
    super.key,
    required this.card,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.isDraggable = false,
  });

  ExpiryStatus _getExpiryStatus() {
    final now = DateTime.now();
    final expiryParts = card.expiryDate.split('/');
    if (expiryParts.length != 2) return ExpiryStatus.valid;

    final month = int.tryParse(expiryParts[0]);
    final year = int.tryParse(expiryParts[1]);
    if (month == null || year == null) return ExpiryStatus.valid;

    // Handle 2-digit year (e.g., "25" means "2025")
    final fullYear = year < 100 ? 2000 + year : year;
    final expiryDate = DateTime(fullYear, month + 1, 0); // Last day of expiry month

    if (expiryDate.isBefore(now)) {
      return ExpiryStatus.expired;
    } else if (expiryDate.year == now.year && expiryDate.month == now.month) {
      return ExpiryStatus.expiringThisMonth;
    } else {
      return ExpiryStatus.valid;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expiryStatus = _getExpiryStatus();

    Widget child = Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Drag handle (only show if draggable)
                if (isDraggable) ...[
                  Icon(
                    Icons.drag_handle,
                    color: Colors.white.withValues(alpha: 0.5),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                ],

                // Bank logo placeholder and card type icon
                Container(
                  width: 60,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _getCardTypeColor(),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getCardTypeIcon(),
                    color: Colors.white,
                    size: 24,
                  ),
                ),

                const SizedBox(width: 16),

                // Card details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            card.bankName,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (card.isDefault) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.success,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'PRIMARY',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        card.maskedCardNumber,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                              letterSpacing: 1.0,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        card.cardTypeText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                      ),
                    ],
                  ),
                ),

                // Action buttons
                Row(
                  children: [
                    IconButton(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      color: AppTheme.accentBlue,
                      iconSize: 20,
                    ),
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                      color: AppTheme.error,
                      iconSize: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Stack(
      children: [
        child,
        // Expiry status indicator
        if (expiryStatus != ExpiryStatus.valid)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: expiryStatus == ExpiryStatus.expired
                    ? Colors.red.withValues(alpha: 0.9)
                    : Colors.orange.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                expiryStatus == ExpiryStatus.expired
                    ? 'EXPIRED'
                    : 'EXPIRES THIS MONTH',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ),
      ],
    );
  }

  Color _getCardTypeColor() {
    switch (card.cardType) {
      case CardType.visa:
        return const Color(0xFF1A1F71);
      case CardType.mastercard:
        return const Color(0xFFEB001B);
      case CardType.americanExpress:
        return const Color(0xFF006FCF);
      case CardType.discover:
        return const Color(0xFFFF6000);
      default:
        return AppTheme.primaryBlue;
    }
  }

  IconData _getCardTypeIcon() {
    switch (card.cardType) {
      case CardType.visa:
        return FontAwesomeIcons.ccVisa;
      case CardType.mastercard:
        return FontAwesomeIcons.ccMastercard;
      case CardType.americanExpress:
        return FontAwesomeIcons.ccAmex;
      case CardType.discover:
        return FontAwesomeIcons.ccDiscover;
      case CardType.dinersClub:
        return FontAwesomeIcons.ccDinersClub;
      default:
        return Icons.credit_card;
    }
  }
}