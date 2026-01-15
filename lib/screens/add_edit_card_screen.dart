import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/cards/cards_bloc.dart';
import '../models/credit_card.dart';
import '../theme/app_theme.dart';
import '../utils/form_validators.dart';
import '../widgets/glass_container.dart';
import '../data/repositories/custom_category_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AddEditCardScreen extends StatefulWidget {
  final CreditCard? card; // null for add mode, CreditCard instance for edit mode

  const AddEditCardScreen({
    super.key,
    this.card,
  });

  @override
  State<AddEditCardScreen> createState() => _AddEditCardScreenState();
}

class _AddEditCardScreenState extends State<AddEditCardScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Form controllers
  final _cardNumberController = TextEditingController();
  final _cardHolderNameController = TextEditingController();
  final _expiryDateController = TextEditingController();
  final _cvvController = TextEditingController();
  final _pinController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _creditLimitController = TextEditingController();
  final _annualChargeController = TextEditingController();
  final _priorityController = TextEditingController();
  final _rewardPointsPerRupeeController = TextEditingController();
  final _rewardPointsController = TextEditingController();
  final _rupeesController = TextEditingController();
  final _oneRewardPointValueController = TextEditingController();
  final _annualFeeWaiverLimitController = TextEditingController();
  final _coBrandedPartnerController = TextEditingController();
  final _addOnParentCardController = TextEditingController();
  final _customUsagePurposeController = TextEditingController();

  // Form state variables
  CardType _selectedCardType = CardType.unknown;
  bool _isDefault = false;
  bool _isPaidCard = false;
  bool _isCoBranded = false;
  bool _isAddOnCard = false;
  List<UsagePurpose> _selectedUsagePurposes = [];
  List<String> _selectedCustomUsagePurposes = [];
  List<String> _customCategories = [];
  DateTime? _annualStatementDate;
  List<AcceleratedRewardCategory> _acceleratedRewardCategories = [];
  late final CustomCategoryRepository _categoryRepository;

  // UI state
  bool _isLoading = false;
  bool _showOptionalFields = false;
  bool _obscureCVV = true;
  bool _obscurePIN = true;

  @override
  void initState() {
    super.initState();
    _categoryRepository = CustomCategoryRepositoryImpl(const FlutterSecureStorage());
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();

    // Load custom categories
    _loadCustomCategories();

    // Initialize form if editing
    if (widget.card != null) {
      _initializeFormWithCard(widget.card!);
    }
  }

  Future<void> _loadCustomCategories() async {
    try {
      final categories = await _categoryRepository.getCustomCategories();
      setState(() {
        _customCategories = categories;
      });
    } catch (e) {
      // Handle error silently or show a snackbar if needed
    }
  }

  String? _getCustomUsagePurposeText() {
    final customText = _customUsagePurposeController.text.trim();
    final selectedCustomCategories = _selectedCustomUsagePurposes.join(', ');

    if (customText.isNotEmpty && selectedCustomCategories.isNotEmpty) {
      return '$customText, $selectedCustomCategories';
    } else if (customText.isNotEmpty) {
      return customText;
    } else if (selectedCustomCategories.isNotEmpty) {
      return selectedCustomCategories;
    }
    return null;
  }

  List<UsagePurpose> _getEffectiveUsagePurposes() {
    final purposes = List<UsagePurpose>.from(_selectedUsagePurposes);
    if (_selectedCustomUsagePurposes.isNotEmpty || _customUsagePurposeController.text.trim().isNotEmpty) {
      if (!purposes.contains(UsagePurpose.custom)) {
        purposes.add(UsagePurpose.custom);
      }
    }
    return purposes;
  }

  void _parseCustomUsagePurpose(String customPurpose) {
    // Wait for custom categories to load, then parse
    Future.delayed(const Duration(milliseconds: 100), () {
      final parts = customPurpose.split(', ');
      final customCategories = <String>[];
      final otherParts = <String>[];

      for (final part in parts) {
        if (_customCategories.contains(part.trim())) {
          customCategories.add(part.trim());
        } else {
          otherParts.add(part.trim());
        }
      }

      setState(() {
        _selectedCustomUsagePurposes = customCategories;
        _customUsagePurposeController.text = otherParts.join(', ');
      });
    });
  }

  String? _getRewardPointsValidationError() {
    final rpValue = _rewardPointsController.text.trim();
    final rupeesValue = _rupeesController.text.trim();

    // Only validate if at least one field has a value
    if (rpValue.isEmpty && rupeesValue.isEmpty) {
      return null;
    }

    // Validate RP field
    if (rpValue.isNotEmpty) {
      final rpError = CreditCardValidators.validateRewardPoints(rpValue);
      if (rpError != null) {
        return rpError;
      }
    }

    // Validate Rupees field
    if (rupeesValue.isNotEmpty) {
      final rupeesError = CreditCardValidators.validateRupees(rupeesValue);
      if (rupeesError != null) {
        return rupeesError;
      }
    }

    // Both fields must be filled if one is filled
    if ((rpValue.isNotEmpty && rupeesValue.isEmpty) || (rpValue.isEmpty && rupeesValue.isNotEmpty)) {
      return 'Both RP and ₹ values are required';
    }

    return null;
  }

  void _initializeFormWithCard(CreditCard card) {
    _cardNumberController.text = card.cardNumber;
    _cardHolderNameController.text = card.cardHolderName;
    _expiryDateController.text = card.expiryDate;
    _cvvController.text = card.cvv ?? '';
    _pinController.text = card.cardPin ?? '';
    _bankNameController.text = card.bankName;
    _creditLimitController.text = card.creditLimit?.toString() ?? '';
    _annualChargeController.text = card.annualCharge?.toString() ?? '';
    _priorityController.text = card.priority.toString();
    _rewardPointsPerRupeeController.text = card.rewardPointsPerRupee?.toString() ?? '';

    // Parse reward points per rupee if available
    if (card.rewardPointsPerRupee != null) {
      // If it's like "1 RP for 100 rupees", we extract the values
      _rewardPointsController.text = '1';
      _rupeesController.text = card.rewardPointsPerRupee!.toString();
    }
    _oneRewardPointValueController.text = card.oneRewardPointValue?.toString() ?? '';
    _annualFeeWaiverLimitController.text = card.annualFeeWaiverLimit?.toString() ?? '';
    _coBrandedPartnerController.text = card.coBrandedPartner ?? '';
    _addOnParentCardController.text = card.addOnParentCard ?? '';
    _customUsagePurposeController.text = card.customUsagePurpose ?? '';

    _selectedCardType = card.cardType;
    _isDefault = card.isDefault;
    _isPaidCard = card.isPaidCard;
    _isCoBranded = card.isCoBranded;
    _isAddOnCard = card.isAddOnCard;
    _selectedUsagePurposes = List.from(card.usagePurposes.where((purpose) => purpose != UsagePurpose.custom));
    _annualStatementDate = card.annualStatementDate;
    _acceleratedRewardCategories = List.from(card.acceleratedRewardCategories);

    // Parse custom usage purpose to extract custom categories
    if (card.customUsagePurpose != null && card.customUsagePurpose!.isNotEmpty) {
      _parseCustomUsagePurpose(card.customUsagePurpose!);
    }

    // Show optional fields if there's data
    _showOptionalFields = _shouldShowOptionalFields();
  }

  bool _shouldShowOptionalFields() {
    return _cvvController.text.isNotEmpty ||
           _pinController.text.isNotEmpty ||
           _bankNameController.text.isNotEmpty ||
           _creditLimitController.text.isNotEmpty ||
           _annualChargeController.text.isNotEmpty ||
           _priorityController.text != '0' ||
           _selectedUsagePurposes.isNotEmpty ||
           _isPaidCard ||
           _isCoBranded ||
           _coBrandedPartnerController.text.isNotEmpty ||
           _isAddOnCard ||
           _addOnParentCardController.text.isNotEmpty ||
           _customUsagePurposeController.text.isNotEmpty ||
           _annualStatementDate != null ||
           _rewardPointsPerRupeeController.text.isNotEmpty ||
           _oneRewardPointValueController.text.isNotEmpty ||
           _annualFeeWaiverLimitController.text.isNotEmpty ||
           _acceleratedRewardCategories.isNotEmpty;
  }

  @override
  void dispose() {
    _animationController.dispose();
    _cardNumberController.dispose();
    _cardHolderNameController.dispose();
    _expiryDateController.dispose();
    _cvvController.dispose();
    _pinController.dispose();
    _bankNameController.dispose();
    _creditLimitController.dispose();
    _annualChargeController.dispose();
    _priorityController.dispose();
    _rewardPointsPerRupeeController.dispose();
    _rewardPointsController.dispose();
    _rupeesController.dispose();
    _oneRewardPointValueController.dispose();
    _annualFeeWaiverLimitController.dispose();
    _coBrandedPartnerController.dispose();
    _addOnParentCardController.dispose();
    _customUsagePurposeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.primaryGradient,
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              children: [
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        _buildRequiredFieldsSection(),
                        const SizedBox(height: 20),
                        _buildOptionalFieldsToggle(),
                        if (_showOptionalFields) ...[
                          const SizedBox(height: 20),
                          _buildOptionalFieldsSection(),
                        ],
                        const SizedBox(height: 120), // Extra padding for footer
                      ],
                    ),
                  ),
                ),
                // Fixed footer section
                _buildFooterSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        widget.card == null ? 'Add Credit Card' : 'Edit Credit Card',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
      ),
    );
  }

  Widget _buildRequiredFieldsSection() {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Required Information',
            Icons.credit_card,
            'Fill in the essential card details',
          ),
          const SizedBox(height: 20),
          _buildCardNumberField(),
          const SizedBox(height: 16),
          _buildCardHolderNameField(),
          const SizedBox(height: 16),
          _buildExpiryDateField(),
          const SizedBox(height: 16),
          _buildCardBrandPicker(),
          const SizedBox(height: 16),
          _buildDefaultCardToggle(),
        ],
      ),
    );
  }

  Widget _buildOptionalFieldsToggle() {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: () {
          setState(() {
            _showOptionalFields = !_showOptionalFields;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Icon(
                _showOptionalFields ? Icons.expand_less : Icons.expand_more,
                color: Colors.white,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Additional Details',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _showOptionalFields
                          ? 'Tap to hide optional fields'
                          : 'Tap to show security, rewards & other details',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionalFieldsSection() {
    return Column(
      children: [
        // Security fields
        _buildSecuritySection(),
        const SizedBox(height: 20),

        // Financial details
        _buildFinancialSection(),
        const SizedBox(height: 20),

        // Usage and preferences
        _buildUsageSection(),
        const SizedBox(height: 20),

        // Rewards section
        _buildRewardsSection(),
      ],
    );
  }

  Widget _buildSecuritySection() {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Security (Optional)',
            Icons.security,
            'These fields are optional for security reasons',
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              // const SizedBox(width: 10),
              Expanded(
                child: _buildCVVField(),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPINField(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialSection() {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Financial Details',
            Icons.account_balance,
            'Credit limit, fees and charges',
          ),
          const SizedBox(height: 20),
          _buildBankNameField(),
          const SizedBox(height: 16),
          _buildCreditLimitField(),
          const SizedBox(height: 16),
          _buildCardTypeToggles(),
          const SizedBox(height: 16),
          if (_isCoBranded) ...[
            _buildCoBrandedPartnerField(),
            const SizedBox(height: 16),
          ],
          if (_isAddOnCard) ...[
            _buildAddOnParentCardField(),
            const SizedBox(height: 16),
          ],
          if (_isPaidCard) ...[
            _buildAnnualChargeField(),
            const SizedBox(height: 16),
            _buildAnnualFeeWaiverLimitField(),
            const SizedBox(height: 16),
            _buildAnnualStatementDateField(),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildUsageSection() {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Usage & Preferences',
            Icons.settings,
            'How you plan to use this card',
          ),
          const SizedBox(height: 20),
          _buildPriorityField(),
          const SizedBox(height: 16),
          _buildUsagePurposesField(),
        ],
      ),
    );
  }

  Widget _buildRewardsSection() {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Rewards Program',
            Icons.card_giftcard,
            'Reward points and benefits',
          ),
          const SizedBox(height: 20),
          _buildRewardPointsPerRupeeField(),
          const SizedBox(height: 16),
          _buildOneRewardPointValueField(),
          const SizedBox(height: 16),
          _buildAcceleratedRewardCategoriesField(),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, String subtitle) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.accentTeal.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: AppTheme.accentTeal,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Individual field builders
  Widget _buildCardNumberField() {
    return TextFormField(
      controller: _cardNumberController,
      decoration: _buildInputDecoration(
        label: 'Card Number *',
        hintText: '1234 5678 9012 3456',
        prefixIcon: Icons.credit_card,
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [CardNumberInputFormatter()],
      validator: CreditCardValidators.validateCardNumber,
      onChanged: (value) {
        setState(() {
          _selectedCardType = CreditCard.detectCardType(value);
        });
      },
    );
  }

  Widget _buildCardHolderNameField() {
    return TextFormField(
      controller: _cardHolderNameController,
      decoration: _buildInputDecoration(
        label: 'Cardholder Name *',
        hintText: 'John Doe',
        prefixIcon: Icons.person,
      ),
      textCapitalization: TextCapitalization.words,
      validator: CreditCardValidators.validateCardHolderName,
    );
  }

  Widget _buildExpiryDateField() {
    return TextFormField(
      controller: _expiryDateController,
      decoration: _buildInputDecoration(
        label: 'Expiry *',
        hintText: 'MM/YY',
        prefixIcon: Icons.calendar_today,
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [ExpiryDateInputFormatter()],
      validator: CreditCardValidators.validateExpiryDate,
    );
  }

  Widget _buildCardBrandPicker() {
    final bool isAutoDetected = _selectedCardType != CardType.unknown;
    final bool showManualPicker = !isAutoDetected || _cardNumberController.text.length < 4;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.mediumGray.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isAutoDetected ? Icons.auto_awesome : Icons.credit_card,
                color: isAutoDetected ? Colors.green : AppTheme.mediumGray,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                isAutoDetected ? 'Card Brand (Auto-detected)' : 'Card Brand *',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          if (isAutoDetected) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Detected: ${_getCardTypeDisplayName(_selectedCardType)}',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedCardType = CardType.unknown;
                      });
                    },
                    child: Text(
                      'Change',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (showManualPicker) ...[
            const SizedBox(height: 12),
            if (!isAutoDetected)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Enter card number to auto-detect or select manually:',
                  style: TextStyle(
                    color: AppTheme.mediumGray,
                    fontSize: 12,
                  ),
                ),
              ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildCardBrandOption(CardType.visa, 'VISA', Icons.credit_card),
                _buildCardBrandOption(CardType.mastercard, 'Mastercard', Icons.credit_card),
                _buildCardBrandOption(CardType.rupay, 'RuPay', Icons.credit_card),
                _buildCardBrandOption(CardType.americanExpress, 'Amex', Icons.credit_card),
                _buildCardBrandOption(CardType.dinersClub, 'Diners Club', Icons.credit_card),
                _buildCardBrandOption(CardType.discover, 'Discover', Icons.credit_card),
                _buildCardBrandOption(CardType.others, 'Others', Icons.credit_card),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardBrandOption(CardType cardType, String label, IconData icon) {
    final isSelected = _selectedCardType == cardType;

    // Get the appropriate card icon based on card type
    Widget cardIcon = _getCardBrandIcon(cardType, isSelected);

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCardType = cardType;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accentTeal.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.accentTeal : Colors.white.withValues(alpha: 0.2),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 16,
              child: cardIcon,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppTheme.accentTeal : Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getCardBrandIcon(CardType cardType, bool isSelected) {
    IconData iconData;

    switch (cardType) {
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
      case CardType.rupay:
        iconData = Icons.credit_card;
        break;
      default:
        iconData = Icons.credit_card;
    }

    // For FontAwesome card icons, don't specify color to use original colors
    if (cardType == CardType.visa ||
        cardType == CardType.mastercard ||
        cardType == CardType.americanExpress ||
        cardType == CardType.discover ||
        cardType == CardType.dinersClub) {

      // For selected state, add a subtle glow effect while keeping original colors
      if (isSelected) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.3),
                blurRadius: 4,
                spreadRadius: 1,
              ),
            ],
          ),
          child: FaIcon(
            iconData,
            size: 16,
          ),
        );
      }

      return FaIcon(
        iconData,
        size: 16,
      );
    }

    // For non-FontAwesome icons (RuPay, Others, Unknown), use theme colors
    Color iconColor;
    if (cardType == CardType.rupay) {
      iconColor = const Color(0xFF00A651); // RuPay green
    } else {
      iconColor = isSelected ? AppTheme.accentTeal : Colors.white.withValues(alpha: 0.8);
    }

    return Icon(
      iconData,
      size: 16,
      color: iconColor,
    );
  }

  Widget _buildBankNameField() {
    return TextFormField(
      controller: _bankNameController,
      decoration: _buildInputDecoration(
        label: 'Bank Name',
        hintText: 'e.g., HDFC Bank, SBI, ICICI',
        prefixIcon: Icons.account_balance,
      ),
      textCapitalization: TextCapitalization.words,
      validator: (value) => CreditCardValidators.validateBankName(value, isRequired: false),
    );
  }

  Widget _buildCVVField() {
    return TextFormField(
      controller: _cvvController,
      decoration: _buildInputDecoration(
        label: 'cvv',
        hintText: '123',
        prefixIcon: Icons.lock,
      ).copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            _obscureCVV ? Icons.visibility : Icons.visibility_off,
            color: AppTheme.mediumGray,
          ),
          onPressed: () {
            setState(() {
              _obscureCVV = !_obscureCVV;
            });
          },
        ),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      validator: (value) => CreditCardValidators.validateCVV(value, isRequired: false),
      obscureText: _obscureCVV,
    );
  }

  Widget _buildPINField() {
    return TextFormField(
      controller: _pinController,
      decoration: _buildInputDecoration(
        label: 'PIN',
        hintText: '1234',
        prefixIcon: Icons.pin,
      ).copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePIN ? Icons.visibility : Icons.visibility_off,
            color: AppTheme.mediumGray,
          ),
          onPressed: () {
            setState(() {
              _obscurePIN = !_obscurePIN;
            });
          },
        ),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      validator: (value) => CreditCardValidators.validatePIN(value, isRequired: false),
      obscureText: _obscurePIN,
    );
  }

  Widget _buildCreditLimitField() {
    return TextFormField(
      controller: _creditLimitController,
      decoration: _buildInputDecoration(
        label: 'Credit Limit',
        hintText: '₹50,000',
        prefixIcon: Icons.currency_rupee_sharp,
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyInputFormatter()],
      validator: CreditCardValidators.validateCreditLimit,
    );
  }

  Widget _buildCoBrandedPartnerField() {
    return TextFormField(
      controller: _coBrandedPartnerController,
      decoration: _buildInputDecoration(
        label: 'Co-branded Partner',
        hintText: 'e.g., Amazon, Flipkart, Netflix, Walmart',
        prefixIcon: Icons.business,
      ),
      textCapitalization: TextCapitalization.words,
      validator: (value) => CreditCardValidators.validateCoBrandedPartner(value, isRequired: _isCoBranded),
    );
  }

  Widget _buildAddOnParentCardField() {
    return TextFormField(
      controller: _addOnParentCardController,
      decoration: _buildInputDecoration(
        label: 'Parent Card Details',
        hintText: 'e.g., HDFC Regalia Gold, Primary account holder name',
        prefixIcon: Icons.credit_card_outlined,
      ),
      textCapitalization: TextCapitalization.words,
      validator: (value) => CreditCardValidators.validateAddOnParentCard(value, isRequired: _isAddOnCard),
    );
  }

  Widget _buildDefaultCardToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SwitchListTile(
        title: Text(
          'Set as Default Card',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          'Use this card as your primary card',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        value: _isDefault,
        onChanged: (value) {
          setState(() {
            _isDefault = value;
          });
        },
        activeThumbColor: AppTheme.accentTeal,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }

  Widget _buildCardTypeToggles() {
    return Column(
      children: [
        _buildToggleRow(
          'Paid Card',
          'This card has annual fees',
          _isPaidCard,
          (value) {
            setState(() {
              _isPaidCard = value;
            });
          },
        ),
        const SizedBox(height: 8),
        _buildToggleRow(
          'Co-branded Card',
          'Partnership card with other brands',
          _isCoBranded,
          (value) {
            setState(() {
              _isCoBranded = value;
            });
          },
        ),
        const SizedBox(height: 8),
        _buildToggleRow(
          'Add-on Card',
          'Additional card to main account',
          _isAddOnCard,
          (value) {
            setState(() {
              _isAddOnCard = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildToggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SwitchListTile(
        title: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppTheme.accentTeal,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }

  Widget _buildAnnualChargeField() {
    return TextFormField(
      controller: _annualChargeController,
      decoration: _buildInputDecoration(
        label: 'Annual Charge',
        hintText: '₹5,000',
        prefixIcon: Icons.account_balance_wallet,
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyInputFormatter()],
      validator: CreditCardValidators.validateAnnualCharge,
    );
  }

  Widget _buildAnnualFeeWaiverLimitField() {
    return TextFormField(
      controller: _annualFeeWaiverLimitController,
      decoration: _buildInputDecoration(
        label: 'Annual Fee Waiver Limit',
        hintText: '₹2,00,000 (spending needed for fee waiver)',
        prefixIcon: Icons.money_off,
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyInputFormatter()],
      validator: CreditCardValidators.validateCreditLimit,
    );
  }

  Widget _buildAnnualStatementDateField() {
    return GestureDetector(
      onTap: _selectAnnualStatementDate,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.mediumGray.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              color: AppTheme.mediumGray,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Annual Statement Date',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _annualStatementDate != null
                        ? '${_getMonthName(_annualStatementDate!.month)} ${_annualStatementDate!.year}'
                        : 'Select month and year',
                    style: TextStyle(
                      color: _annualStatementDate != null
                          ? Colors.white
                          : AppTheme.darkGray,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityField() {
    return TextFormField(
      controller: _priorityController,
      decoration: _buildInputDecoration(
        label: 'Display Priority',
        hintText: '0 (higher numbers appear first)',
        prefixIcon: Icons.priority_high,
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: CreditCardValidators.validatePriority,
    );
  }

  Widget _buildUsagePurposesField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.darkGray.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.category,
                color: AppTheme.mediumGray,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'Usage Purposes',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // Default usage purposes
              ...UsagePurpose.values.where((purpose) => purpose != UsagePurpose.custom).map<Widget>((purpose) {
                final isSelected = _selectedUsagePurposes.contains(purpose);
                return FilterChip(
                  label: Text(
                    CreditCard.getUsagePurposeDisplayName(purpose),
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.darkGray,
                      fontSize: 12,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedUsagePurposes.add(purpose);
                      } else {
                        _selectedUsagePurposes.remove(purpose);
                      }
                    });
                  },
                  selectedColor: AppTheme.accentTeal,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  side: BorderSide(
                    color: isSelected
                        ? AppTheme.accentTeal
                        : Colors.white.withValues(alpha: 0.2),
                  ),
                );
              }),
              // Custom categories
              ..._customCategories.map<Widget>((category) {
                final isSelected = _selectedCustomUsagePurposes.contains(category);
                return FilterChip(
                  label: Text(
                    category,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.darkGray,
                      fontSize: 12,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedCustomUsagePurposes.add(category);
                      } else {
                        _selectedCustomUsagePurposes.remove(category);
                      }
                    });
                  },
                  selectedColor: AppTheme.accentBlue,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  side: BorderSide(
                    color: isSelected
                        ? AppTheme.accentBlue
                        : Colors.white.withValues(alpha: 0.2),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Custom categories are loaded from Settings > Manage Usage Categories',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
          // Show custom usage purpose if selected
          if (_selectedUsagePurposes.contains(UsagePurpose.custom)) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _customUsagePurposeController,
              decoration: _buildInputDecoration(
                label: 'Custom Usage Purpose',
                hintText: 'e.g., Business expenses, Family shopping',
                prefixIcon: Icons.edit,
              ),
              textCapitalization: TextCapitalization.words,
              validator: (value) => CreditCardValidators.validateCustomUsagePurpose(
                value,
                isRequired: _selectedUsagePurposes.contains(UsagePurpose.custom),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRewardPointsPerRupeeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rewards Program',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Example: 3 RP for ₹150 spent',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.7),
              ),
        ),
        const SizedBox(height: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _rewardPointsController,
                    decoration: _buildInputDecoration(
                      label: 'RP',
                      hintText: '1',
                      prefixIcon: Icons.star,
                    ).copyWith(errorStyle: const TextStyle(height: 0.01, color: Colors.transparent)),
                    keyboardType: TextInputType.text,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9%.]')),
                    ],
                    validator: (value) => null, // Handled by shared validator
                    onChanged: (value) => setState(() {}), // Trigger rebuild for error display
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'for ₹',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _rupeesController,
                    decoration: _buildInputDecoration(
                      label: '₹',
                      hintText: '100',
                      prefixIcon: Icons.currency_rupee,
                    ).copyWith(errorStyle: const TextStyle(height: 0.01, color: Colors.transparent)),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) => null, // Handled by shared validator
                    onChanged: (value) => setState(() {}), // Trigger rebuild for error display
                  ),
                ),
              ],
            ),
            // Shared error display
            if (_getRewardPointsValidationError() != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Text(
                  _getRewardPointsValidationError()!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildOneRewardPointValueField() {
    return TextFormField(
      controller: _oneRewardPointValueController,
      decoration: _buildInputDecoration(
        label: '1RP Value',
        hintText: '0.25 (1RP = ₹0.25)',
        prefixIcon: Icons.star,
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyInputFormatter()],
      validator: CreditCardValidators.validateRewardPoints,
    );
  }

  Widget _buildAcceleratedRewardCategoriesField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.darkGray.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.rocket_launch,
                color: AppTheme.mediumGray,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Accelerated Reward Categories',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                onPressed: _addAcceleratedRewardCategory,
                child: Text(
                  'Add',
                  style: TextStyle(color: AppTheme.accentTeal),
                ),
              ),
            ],
          ),
          if (_acceleratedRewardCategories.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._acceleratedRewardCategories.asMap().entries.map((entry) {
              final index = entry.key;
              final category = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.categoryName,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${category.rewardPointsPerRupee} RP per ₹1',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _editAcceleratedRewardCategory(index, category),
                          icon: Icon(
                            Icons.edit_outlined,
                            color: AppTheme.accentTeal,
                            size: 18,
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _acceleratedRewardCategories.removeAt(index);
                            });
                          },
                          icon: Icon(
                            Icons.delete_outline,
                            color: AppTheme.error,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildFooterSection() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // Create a glassmorphism effect that blends with the gradient
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            AppTheme.primaryTeal.withValues(alpha: 0.1),
            AppTheme.backgroundDark.withValues(alpha: 0.95),
          ],
          stops: const [0.0, 0.3, 1.0],
        ),
        // Subtle border that integrates with theme
        border: Border(
          top: BorderSide(
            color: AppTheme.accentTeal.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        // Add subtle shadow for depth
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Row(
            children: [
              // Cancel button - give it more space to prevent truncation
              Expanded(
                flex: 3, // Increased from 1 to 3 for more space
                child: SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      // Glassmorphism background that fits the theme
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      foregroundColor: Colors.white.withValues(alpha: 0.9),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                      // Add subtle hover effect
                      overlayColor: WidgetStateColor.resolveWith((states) =>
                        Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Save/Update button - primary action gets more space
              Expanded(
                flex: 5, // Adjusted from 2 to 5 for better balance
                child: SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveCard,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Icon(
                            widget.card == null ? Icons.save : Icons.update,
                            size: 18
                          ),
                    label: Text(
                      _isLoading
                          ? 'Saving...'
                          : widget.card == null
                              ? 'Save Card'
                              : 'Update Card',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      // Beautiful gradient that matches theme
                      backgroundColor: _isLoading
                          ? AppTheme.accentTeal.withValues(alpha: 0.6)
                          : AppTheme.accentTeal,
                      foregroundColor: Colors.white,
                      elevation: _isLoading ? 0 : 8,
                      shadowColor: AppTheme.accentTeal.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      // Enhanced visual feedback
                      overlayColor: WidgetStateColor.resolveWith((states) =>
                        Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    required String hintText,
    required IconData prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Icon(
          prefixIcon,
          color: AppTheme.mediumGray,
          size: 20,
        ),
      ),
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      filled: true,
      fillColor: AppTheme.surfaceLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: AppTheme.mediumGray.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.accentTeal, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.error, width: 2),
      ),
      hintStyle: TextStyle(
        color: AppTheme.mediumGray,
        fontSize: 14,
      ),
      labelStyle: TextStyle(
        color: AppTheme.mediumGray,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: const TextStyle(
        color: AppTheme.accentTeal,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      errorStyle: const TextStyle(
        color: AppTheme.error,
        fontSize: 12,
      ),
    );
  }

  void _selectAnnualStatementDate() async {
    final now = DateTime.now();
    final initialDate = _annualStatementDate ?? now;

    // Show month and year picker
    final date = await showDialog<DateTime>(
      context: context,
      builder: (context) => _MonthYearPickerDialog(
        initialDate: initialDate,
      ),
    );

    if (date != null) {
      setState(() {
        _annualStatementDate = date;
      });
    }
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  double? _calculateRewardPointsPerRupee() {
    if (_rewardPointsController.text.isEmpty || _rupeesController.text.isEmpty) {
      return null;
    }

    final rewardPoints = double.tryParse(_rewardPointsController.text);
    final rupees = double.tryParse(_rupeesController.text);

    if (rewardPoints == null || rupees == null || rupees == 0) {
      return null;
    }

    // Store the rupees value (1 RP for X rupees)
    return rupees;
  }

  void _addAcceleratedRewardCategory() {
    showDialog(
      context: context,
      builder: (context) => _AddAcceleratedRewardDialog(
        onAdd: (category) {
          setState(() {
            _acceleratedRewardCategories.add(category);
          });
        },
      ),
    );
  }

  void _editAcceleratedRewardCategory(int index, AcceleratedRewardCategory category) {
    showDialog(
      context: context,
      builder: (context) => _AddAcceleratedRewardDialog(
        category: category,
        onAdd: (updatedCategory) {
          setState(() {
            _acceleratedRewardCategories[index] = updatedCategory;
          });
        },
      ),
    );
  }


  void _saveCard() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final cardsBloc = context.read<CardsBloc>();

      final card = CreditCard(
        id: widget.card?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        cardNumber: _cardNumberController.text,
        cardHolderName: _cardHolderNameController.text,
        expiryDate: _expiryDateController.text,
        cvv: _cvvController.text.isEmpty ? null : _cvvController.text,
        cardPin: _pinController.text.isEmpty ? null : _pinController.text,
        cardType: _selectedCardType,
        bankName: _bankNameController.text,
        isDefault: _isDefault,
        priority: int.tryParse(_priorityController.text) ?? 0,
        usagePurposes: _getEffectiveUsagePurposes(),
        isPaidCard: _isPaidCard,
        annualCharge: _annualChargeController.text.isEmpty
            ? null
            : double.tryParse(_annualChargeController.text.replaceAll(',', '')),
        annualStatementDate: _annualStatementDate,
        isCoBranded: _isCoBranded,
        coBrandedPartner: _coBrandedPartnerController.text.isEmpty ? null : _coBrandedPartnerController.text,
        isAddOnCard: _isAddOnCard,
        addOnParentCard: _addOnParentCardController.text.isEmpty ? null : _addOnParentCardController.text,
        customUsagePurpose: _getCustomUsagePurposeText(),
        creditLimit: _creditLimitController.text.isEmpty
            ? null
            : double.tryParse(_creditLimitController.text.replaceAll(',', '')),
        annualFeeWaiverLimit: _annualFeeWaiverLimitController.text.isEmpty
            ? null
            : double.tryParse(_annualFeeWaiverLimitController.text.replaceAll(',', '')),
        rewardPointsPerRupee: _calculateRewardPointsPerRupee(),
        oneRewardPointValue: _oneRewardPointValueController.text.isEmpty
            ? null
            : double.tryParse(_oneRewardPointValueController.text),
        acceleratedRewardCategories: _acceleratedRewardCategories,
      );

      if (widget.card == null) {
        cardsBloc.add(AddCard(card));
      } else {
        cardsBloc.add(UpdateCard(card));
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.card == null ? 'Card added successfully!' : 'Card updated successfully!',
            ),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getCardTypeDisplayName(CardType cardType) {
    switch (cardType) {
      case CardType.visa:
        return 'VISA';
      case CardType.mastercard:
        return 'Mastercard';
      case CardType.americanExpress:
        return 'American Express';
      case CardType.discover:
        return 'Discover';
      case CardType.dinersClub:
        return 'Diners Club';
      case CardType.rupay:
        return 'RuPay';
      case CardType.others:
        return 'Others';
      case CardType.unknown:
        return 'Unknown';
    }
  }
}

class _AddAcceleratedRewardDialog extends StatefulWidget {
  final Function(AcceleratedRewardCategory) onAdd;
  final AcceleratedRewardCategory? category;

  const _AddAcceleratedRewardDialog({
    required this.onAdd,
    this.category,
  });

  @override
  State<_AddAcceleratedRewardDialog> createState() => _AddAcceleratedRewardDialogState();
}

class _AddAcceleratedRewardDialogState extends State<_AddAcceleratedRewardDialog> {
  final _categoryNameController = TextEditingController();
  final _rewardPointsController = TextEditingController();
  final _rupeesController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    if (widget.category != null) {
      _categoryNameController.text = widget.category!.categoryName;
      // Parse the existing value - assuming it's stored as points per rupee
      _rewardPointsController.text = widget.category!.rewardPointsPerRupee.toString();
      _rupeesController.text = '1'; // Default to per rupee
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Text(
        widget.category == null ? 'Add Accelerated Reward Category' : 'Edit Accelerated Reward Category',
        style: TextStyle(color: Colors.white),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _categoryNameController,
              decoration: InputDecoration(
                labelText: 'Category Name',
                hintText: 'e.g., Dining, Fuel',
                filled: true,
                fillColor: AppTheme.surfaceDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                labelStyle: TextStyle(color: Colors.white),
                hintStyle: TextStyle(color: AppTheme.mediumGray),
              ),
              style: TextStyle(color: Colors.white),
              validator: CreditCardValidators.validateCategoryName,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _rewardPointsController,
                    decoration: InputDecoration(
                      labelText: 'RP',
                      hintText: '3',
                      filled: true,
                      fillColor: AppTheme.surfaceDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      labelStyle: TextStyle(color: Colors.white),
                      hintStyle: TextStyle(color: AppTheme.mediumGray),
                    ),
                    style: TextStyle(color: Colors.white),
                    keyboardType: TextInputType.text,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9%.]')),
                    ],
                    validator: CreditCardValidators.validateRewardPoints,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'for ₹',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _rupeesController,
                    decoration: InputDecoration(
                      labelText: '₹',
                      hintText: '150',
                      filled: true,
                      fillColor: AppTheme.surfaceDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      labelStyle: TextStyle(color: Colors.white),
                      hintStyle: TextStyle(color: AppTheme.mediumGray),
                    ),
                    style: TextStyle(color: Colors.white),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: CreditCardValidators.validateRewardPoints,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: AppTheme.mediumGray)),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final rewardPoints = double.parse(_rewardPointsController.text);
              final rupees = double.parse(_rupeesController.text);
              final pointsPerRupee = rewardPoints / rupees;

              final category = AcceleratedRewardCategory(
                categoryName: _categoryNameController.text.trim(),
                rewardPointsPerRupee: pointsPerRupee,
              );
              widget.onAdd(category);
              Navigator.of(context).pop();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentTeal,
            foregroundColor: Colors.white,
          ),
          child: Text(widget.category == null ? 'Add' : 'Update'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _categoryNameController.dispose();
    _rewardPointsController.dispose();
    _rupeesController.dispose();
    super.dispose();
  }
}

class _MonthYearPickerDialog extends StatefulWidget {
  final DateTime initialDate;

  const _MonthYearPickerDialog({required this.initialDate});

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _selectedMonth;
  late int _selectedYear;

  @override
  void initState() {
    super.initState();
    _selectedMonth = widget.initialDate.month;
    _selectedYear = widget.initialDate.year;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Text(
        'Select Statement Month & Year',
        style: TextStyle(color: Colors.white),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Month picker
          DropdownButtonFormField<int>(
            initialValue: _selectedMonth,
            decoration: InputDecoration(
              labelText: 'Month',
              filled: true,
              fillColor: AppTheme.surfaceDark,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              labelStyle: TextStyle(color: Colors.white),
            ),
            dropdownColor: AppTheme.surfaceDark,
            style: TextStyle(color: Colors.white),
            items: List.generate(12, (index) {
              final month = index + 1;
              return DropdownMenuItem(
                value: month,
                child: Text(_getMonthName(month)),
              );
            }),
            onChanged: (value) {
              setState(() {
                _selectedMonth = value!;
              });
            },
          ),
          const SizedBox(height: 16),
          // Year picker
          DropdownButtonFormField<int>(
            initialValue: _selectedYear,
            decoration: InputDecoration(
              labelText: 'Year',
              filled: true,
              fillColor: AppTheme.surfaceDark,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              labelStyle: TextStyle(color: Colors.white),
            ),
            dropdownColor: AppTheme.surfaceDark,
            style: TextStyle(color: Colors.white),
            items: List.generate(11, (index) {
              final year = DateTime.now().year - 5 + index;
              return DropdownMenuItem(
                value: year,
                child: Text(year.toString()),
              );
            }),
            onChanged: (value) {
              setState(() {
                _selectedYear = value!;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: AppTheme.mediumGray)),
        ),
        ElevatedButton(
          onPressed: () {
            final selectedDate = DateTime(_selectedYear, _selectedMonth, 1);
            Navigator.of(context).pop(selectedDate);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentTeal,
            foregroundColor: Colors.white,
          ),
          child: Text('Select'),
        ),
      ],
    );
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
}