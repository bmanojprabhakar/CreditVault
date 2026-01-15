// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'credit_card.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AcceleratedRewardCategory _$AcceleratedRewardCategoryFromJson(
  Map<String, dynamic> json,
) => AcceleratedRewardCategory(
  categoryName: json['categoryName'] as String,
  rewardPointsPerRupee: (json['rewardPointsPerRupee'] as num).toDouble(),
);

Map<String, dynamic> _$AcceleratedRewardCategoryToJson(
  AcceleratedRewardCategory instance,
) => <String, dynamic>{
  'categoryName': instance.categoryName,
  'rewardPointsPerRupee': instance.rewardPointsPerRupee,
};

CreditCard _$CreditCardFromJson(Map<String, dynamic> json) => CreditCard(
  id: json['id'] as String,
  cardNumber: json['cardNumber'] as String,
  cardHolderName: json['cardHolderName'] as String,
  expiryDate: json['expiryDate'] as String,
  cvv: json['cvv'] as String?,
  cardPin: json['cardPin'] as String?,
  cardType: $enumDecode(_$CardTypeEnumMap, json['cardType']),
  bankName: json['bankName'] as String,
  bankLogo: json['bankLogo'] as String?,
  isDefault: json['isDefault'] as bool? ?? false,
  priority: (json['priority'] as num?)?.toInt() ?? 0,
  usagePurposes:
      (json['usagePurposes'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$UsagePurposeEnumMap, e))
          .toList() ??
      const [],
  customUsagePurpose: json['customUsagePurpose'] as String?,
  isPaidCard: json['isPaidCard'] as bool? ?? false,
  annualCharge: (json['annualCharge'] as num?)?.toDouble(),
  annualStatementDate: json['annualStatementDate'] == null
      ? null
      : DateTime.parse(json['annualStatementDate'] as String),
  isCoBranded: json['isCoBranded'] as bool? ?? false,
  coBrandedPartner: json['coBrandedPartner'] as String?,
  isAddOnCard: json['isAddOnCard'] as bool? ?? false,
  addOnParentCard: json['addOnParentCard'] as String?,
  creditLimit: (json['creditLimit'] as num?)?.toDouble(),
  annualFeeWaiverLimit: (json['annualFeeWaiverLimit'] as num?)?.toDouble(),
  rewardPointsPerRupee: (json['rewardPointsPerRupee'] as num?)?.toDouble(),
  oneRewardPointValue: (json['oneRewardPointValue'] as num?)?.toDouble(),
  acceleratedRewardCategories:
      (json['acceleratedRewardCategories'] as List<dynamic>?)
          ?.map(
            (e) =>
                AcceleratedRewardCategory.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const [],
  lastUpdated: json['lastUpdated'] == null
      ? null
      : DateTime.parse(json['lastUpdated'] as String),
);

Map<String, dynamic> _$CreditCardToJson(CreditCard instance) =>
    <String, dynamic>{
      'id': instance.id,
      'cardNumber': instance.cardNumber,
      'cardHolderName': instance.cardHolderName,
      'expiryDate': instance.expiryDate,
      'cvv': instance.cvv,
      'cardPin': instance.cardPin,
      'cardType': _$CardTypeEnumMap[instance.cardType]!,
      'bankName': instance.bankName,
      'bankLogo': instance.bankLogo,
      'isDefault': instance.isDefault,
      'priority': instance.priority,
      'usagePurposes': instance.usagePurposes
          .map((e) => _$UsagePurposeEnumMap[e]!)
          .toList(),
      'customUsagePurpose': instance.customUsagePurpose,
      'isPaidCard': instance.isPaidCard,
      'annualCharge': instance.annualCharge,
      'annualStatementDate': instance.annualStatementDate?.toIso8601String(),
      'isCoBranded': instance.isCoBranded,
      'coBrandedPartner': instance.coBrandedPartner,
      'isAddOnCard': instance.isAddOnCard,
      'addOnParentCard': instance.addOnParentCard,
      'creditLimit': instance.creditLimit,
      'annualFeeWaiverLimit': instance.annualFeeWaiverLimit,
      'rewardPointsPerRupee': instance.rewardPointsPerRupee,
      'oneRewardPointValue': instance.oneRewardPointValue,
      'acceleratedRewardCategories': instance.acceleratedRewardCategories,
      'lastUpdated': instance.lastUpdated.toIso8601String(),
    };

const _$CardTypeEnumMap = {
  CardType.visa: 'visa',
  CardType.mastercard: 'mastercard',
  CardType.americanExpress: 'americanExpress',
  CardType.discover: 'discover',
  CardType.dinersClub: 'dinersClub',
  CardType.rupay: 'rupay',
  CardType.others: 'others',
  CardType.unknown: 'unknown',
};

const _$UsagePurposeEnumMap = {
  UsagePurpose.dining: 'dining',
  UsagePurpose.movies: 'movies',
  UsagePurpose.onlineShopping: 'onlineShopping',
  UsagePurpose.groceries: 'groceries',
  UsagePurpose.fuel: 'fuel',
  UsagePurpose.travel: 'travel',
  UsagePurpose.utilities: 'utilities',
  UsagePurpose.entertainment: 'entertainment',
  UsagePurpose.healthcare: 'healthcare',
  UsagePurpose.education: 'education',
  UsagePurpose.other: 'other',
  UsagePurpose.custom: 'custom',
};
