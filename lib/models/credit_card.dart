import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'credit_card.g.dart';

@JsonEnum()
enum CardType {
  visa,
  mastercard,
  americanExpress,
  discover,
  dinersClub,
  rupay,
  others,
  unknown,
}

@JsonEnum()
enum UsagePurpose {
  dining,
  movies,
  onlineShopping,
  groceries,
  fuel,
  travel,
  utilities,
  entertainment,
  healthcare,
  education,
  other,
  custom,
}

@JsonSerializable()
class AcceleratedRewardCategory extends Equatable {
  final String categoryName;
  final double rewardPointsPerRupee;

  const AcceleratedRewardCategory({
    required this.categoryName,
    required this.rewardPointsPerRupee,
  });

  factory AcceleratedRewardCategory.fromJson(Map<String, dynamic> json) =>
      _$AcceleratedRewardCategoryFromJson(json);

  Map<String, dynamic> toJson() => _$AcceleratedRewardCategoryToJson(this);

  @override
  List<Object?> get props => [categoryName, rewardPointsPerRupee];
}

@JsonSerializable()
class CreditCard extends Equatable {
  // Required fields
  final String id;
  final String cardNumber;
  final String cardHolderName;
  final String expiryDate;

  // Optional security fields
  final String? cvv;
  final String? cardPin;

  // Card identification
  final CardType cardType;
  final String bankName;
  final String? bankLogo;

  // Settings
  final bool isDefault;
  final int priority; // For display order
  final List<UsagePurpose> usagePurposes;
  final String? customUsagePurpose; // Custom usage purpose name when UsagePurpose.custom is selected

  // Financial details
  final bool isPaidCard; // true for paid, false for free
  final double? annualCharge;
  final DateTime? annualStatementDate;
  final bool isCoBranded;
  final String? coBrandedPartner; // Partner details for co-branded cards (e.g., Amazon, Walmart)
  final bool isAddOnCard;
  final String? addOnParentCard; // Parent card name/details for add-on cards
  final double? creditLimit;
  final double? annualFeeWaiverLimit;

  // Reward system
  final double? rewardPointsPerRupee; // 1RP for X rupees (e.g., 1RP for 100 rupees = 100.0)
  final double? oneRewardPointValue; // Value of 1 reward point in rupees
  final List<AcceleratedRewardCategory> acceleratedRewardCategories;

  // Metadata
  final DateTime lastUpdated;

  CreditCard({
    required this.id,
    required this.cardNumber,
    required this.cardHolderName,
    required this.expiryDate,
    this.cvv,
    this.cardPin,
    required this.cardType,
    required this.bankName,
    this.bankLogo,
    this.isDefault = false,
    this.priority = 0,
    this.usagePurposes = const [],
    this.customUsagePurpose,
    this.isPaidCard = false,
    this.annualCharge,
    this.annualStatementDate,
    this.isCoBranded = false,
    this.coBrandedPartner,
    this.isAddOnCard = false,
    this.addOnParentCard,
    this.creditLimit,
    this.annualFeeWaiverLimit,
    this.rewardPointsPerRupee,
    this.oneRewardPointValue,
    this.acceleratedRewardCategories = const [],
    DateTime? lastUpdated,
  }) : lastUpdated = lastUpdated ?? DateTime.now();

  factory CreditCard.fromJson(Map<String, dynamic> json) => _$CreditCardFromJson(json);
  Map<String, dynamic> toJson() => _$CreditCardToJson(this);

  String get maskedCardNumber {
    if (cardNumber.length < 4) return cardNumber;
    return '•••• •••• •••• ${cardNumber.substring(cardNumber.length - 4)}';
  }

  String get cardTypeText {
    switch (cardType) {
      case CardType.visa:
        return 'Visa';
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
      case CardType.unknown:
        return 'Unknown';
      default:
        return 'Others';
    }
  }

  String get formattedCardNumber {
    String cleaned = cardNumber.replaceAll(RegExp(r'\D'), '');
    if (cleaned.length >= 16) {
      return '${cleaned.substring(0, 4)} ${cleaned.substring(4, 8)} ${cleaned.substring(8, 12)} ${cleaned.substring(12, 16)}';
    }
    return cleaned;
  }

  static CardType detectCardType(String cardNumber) {
    String cleaned = cardNumber.replaceAll(RegExp(r'\D'), '');

    // Need at least 4 digits for reliable detection
    if (cleaned.length < 4) {
      return CardType.unknown;
    }

    // Visa: starts with 4 (13, 16, or 19 digits)
    if (cleaned.startsWith('4')) {
      return CardType.visa;
    }

    // Mastercard: 5[1-5]xxxx or 2[2-7]xxxx (16 digits)
    if (cleaned.startsWith(RegExp(r'^5[1-5]')) ||
        cleaned.startsWith(RegExp(r'^2[2-7]'))) {
      return CardType.mastercard;
    }

    // American Express: 34xxxx or 37xxxx (15 digits)
    if (cleaned.startsWith(RegExp(r'^3[47]'))) {
      return CardType.americanExpress;
    }

    // Diners Club: 30[0-5]xxx, 36xxxx, 38xxxx (14 digits)
    if (cleaned.startsWith(RegExp(r'^3[0689]'))) {
      return CardType.dinersClub;
    }

    // Discover: 6011xx, 622[1-9]xx, 64[4-9]xxx, 65xxxx (16 digits)
    if (cleaned.startsWith('6011') ||
        cleaned.startsWith(RegExp(r'^622[1-9]')) ||
        cleaned.startsWith(RegExp(r'^64[4-9]')) ||
        cleaned.startsWith('65')) {
      return CardType.discover;
    }

    // RuPay: 60xxxx, 65xxxx, 81xxxx, 82xxxx (16 digits)
    // But exclude Discover ranges
    if ((cleaned.startsWith('60') && !cleaned.startsWith('6011')) ||
        (cleaned.startsWith('65') && !cleaned.startsWith(RegExp(r'^65[0-9]{2}$'))) ||
        cleaned.startsWith('81') ||
        cleaned.startsWith('82')) {
      return CardType.rupay;
    }

    // If we have enough digits but no match, might be others
    if (cleaned.length >= 13) {
      return CardType.others;
    }

    return CardType.unknown;
  }

  // Utility methods for usage purposes
  String get usagePurposesText {
    if (usagePurposes.isEmpty) return 'General use';
    return usagePurposes
        .map((purpose) => purpose.name.replaceAll(RegExp(r'([A-Z])'), ' \$1').toLowerCase().trim())
        .join(', ');
  }

  static String getUsagePurposeDisplayName(UsagePurpose purpose) {
    switch (purpose) {
      case UsagePurpose.dining:
        return 'Dining';
      case UsagePurpose.movies:
        return 'Movies';
      case UsagePurpose.onlineShopping:
        return 'Online Shopping';
      case UsagePurpose.groceries:
        return 'Groceries';
      case UsagePurpose.fuel:
        return 'Fuel';
      case UsagePurpose.travel:
        return 'Travel';
      case UsagePurpose.utilities:
        return 'Utilities';
      case UsagePurpose.entertainment:
        return 'Entertainment';
      case UsagePurpose.healthcare:
        return 'Healthcare';
      case UsagePurpose.education:
        return 'Education';
      case UsagePurpose.other:
        return 'Other';
      case UsagePurpose.custom:
        return 'Custom';
    }
  }

  CreditCard copyWith({
    String? id,
    String? cardNumber,
    String? cardHolderName,
    String? expiryDate,
    String? cvv,
    String? cardPin,
    CardType? cardType,
    String? bankName,
    String? bankLogo,
    bool? isDefault,
    int? priority,
    List<UsagePurpose>? usagePurposes,
    String? customUsagePurpose,
    bool? isPaidCard,
    double? annualCharge,
    DateTime? annualStatementDate,
    bool? isCoBranded,
    String? coBrandedPartner,
    bool? isAddOnCard,
    String? addOnParentCard,
    double? creditLimit,
    double? annualFeeWaiverLimit,
    double? rewardPointsPerRupee,
    double? oneRewardPointValue,
    List<AcceleratedRewardCategory>? acceleratedRewardCategories,
    DateTime? lastUpdated,
  }) {
    return CreditCard(
      id: id ?? this.id,
      cardNumber: cardNumber ?? this.cardNumber,
      cardHolderName: cardHolderName ?? this.cardHolderName,
      expiryDate: expiryDate ?? this.expiryDate,
      cvv: cvv ?? this.cvv,
      cardPin: cardPin ?? this.cardPin,
      cardType: cardType ?? this.cardType,
      bankName: bankName ?? this.bankName,
      bankLogo: bankLogo ?? this.bankLogo,
      isDefault: isDefault ?? this.isDefault,
      priority: priority ?? this.priority,
      usagePurposes: usagePurposes ?? this.usagePurposes,
      customUsagePurpose: customUsagePurpose ?? this.customUsagePurpose,
      isPaidCard: isPaidCard ?? this.isPaidCard,
      annualCharge: annualCharge ?? this.annualCharge,
      annualStatementDate: annualStatementDate ?? this.annualStatementDate,
      isCoBranded: isCoBranded ?? this.isCoBranded,
      coBrandedPartner: coBrandedPartner ?? this.coBrandedPartner,
      isAddOnCard: isAddOnCard ?? this.isAddOnCard,
      addOnParentCard: addOnParentCard ?? this.addOnParentCard,
      creditLimit: creditLimit ?? this.creditLimit,
      annualFeeWaiverLimit: annualFeeWaiverLimit ?? this.annualFeeWaiverLimit,
      rewardPointsPerRupee: rewardPointsPerRupee ?? this.rewardPointsPerRupee,
      oneRewardPointValue: oneRewardPointValue ?? this.oneRewardPointValue,
      acceleratedRewardCategories: acceleratedRewardCategories ?? this.acceleratedRewardCategories,
      lastUpdated: lastUpdated ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        cardNumber,
        cardHolderName,
        expiryDate,
        cvv,
        cardPin,
        cardType,
        bankName,
        bankLogo,
        isDefault,
        priority,
        usagePurposes,
        customUsagePurpose,
        isPaidCard,
        annualCharge,
        annualStatementDate,
        isCoBranded,
        coBrandedPartner,
        isAddOnCard,
        addOnParentCard,
        creditLimit,
        annualFeeWaiverLimit,
        rewardPointsPerRupee,
        oneRewardPointValue,
        acceleratedRewardCategories,
        lastUpdated,
      ];
}