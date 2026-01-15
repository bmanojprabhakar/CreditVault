import 'package:flutter/foundation.dart';
import '../models/credit_card.dart';

class CardProvider with ChangeNotifier {
  final List<CreditCard> _cards = [
    CreditCard(
      id: '1',
      cardNumber: '4532123456789012',
      cardHolderName: 'John Smith',
      expiryDate: '12/26',
      cvv: '123',
      cardType: CardType.visa,
      bankName: 'Chase Bank',
      isDefault: true,
      priority: 5,
      usagePurposes: [UsagePurpose.dining, UsagePurpose.onlineShopping],
      isPaidCard: true,
      annualCharge: 5000,
      creditLimit: 500000,
      rewardPointsPerRupee: 100,
      oneRewardPointValue: 0.25,
    ),
    CreditCard(
      id: '2',
      cardNumber: '5555666677778888',
      cardHolderName: 'Sarah Johnson',
      expiryDate: '08/25',
      cvv: '456',
      cardType: CardType.mastercard,
      bankName: 'Bank of America',
      priority: 3,
      usagePurposes: [UsagePurpose.groceries, UsagePurpose.fuel],
      isPaidCard: false,
      creditLimit: 200000,
    ),
    CreditCard(
      id: '3',
      cardNumber: '378282246310005',
      cardHolderName: 'Michael Brown',
      expiryDate: '06/27',
      cvv: '7890',
      cardType: CardType.americanExpress,
      bankName: 'American Express',
      priority: 4,
      usagePurposes: [UsagePurpose.travel],
      isPaidCard: true,
      annualCharge: 12000,
      creditLimit: 1000000,
      rewardPointsPerRupee: 50,
      oneRewardPointValue: 0.5,
    ),
    CreditCard(
      id: '4',
      cardNumber: '6011111111111117',
      cardHolderName: 'Emily Davis',
      expiryDate: '03/26',
      cvv: '234',
      cardType: CardType.discover,
      bankName: 'Discover Bank',
      priority: 2,
      usagePurposes: [UsagePurpose.entertainment, UsagePurpose.movies],
      isPaidCard: false,
      creditLimit: 150000,
    ),
    CreditCard(
      id: '5',
      cardNumber: '4000123456789010',
      cardHolderName: 'David Wilson',
      expiryDate: '09/25',
      cvv: '567',
      cardType: CardType.visa,
      bankName: 'Wells Fargo',
      priority: 1,
      usagePurposes: [UsagePurpose.utilities],
      isPaidCard: false,
      creditLimit: 100000,
    ),
  ];

  List<CreditCard> get cards {
    // Sort cards by priority (higher priority first), then by bank name
    List<CreditCard> sortedCards = List.from(_cards);
    sortedCards.sort((a, b) {
      if (a.priority != b.priority) {
        return b.priority.compareTo(a.priority); // Higher priority first
      }
      return a.bankName.compareTo(b.bankName); // Then alphabetically
    });
    return List.unmodifiable(sortedCards);
  }

  CreditCard get defaultCard {
    try {
      return _cards.firstWhere((card) => card.isDefault);
    } catch (e) {
      if (_cards.isNotEmpty) {
        return _cards.first;
      }
      throw StateError('No cards available');
    }
  }

  void addCard(CreditCard card) {
    _cards.add(card);
    notifyListeners();
  }

  void removeCard(String cardId) {
    _cards.removeWhere((card) => card.id == cardId);
    notifyListeners();
  }

  void updateCard(CreditCard updatedCard) {
    final index = _cards.indexWhere((card) => card.id == updatedCard.id);
    if (index != -1) {
      _cards[index] = updatedCard;
      notifyListeners();
    }
  }

  void setDefaultCard(String cardId) {
    for (int i = 0; i < _cards.length; i++) {
      _cards[i] = _cards[i].copyWith(
        isDefault: _cards[i].id == cardId,
      );
    }
    notifyListeners();
  }

  CreditCard? getCardById(String cardId) {
    try {
      return _cards.firstWhere((card) => card.id == cardId);
    } catch (e) {
      return null;
    }
  }

  // Get cards by usage purpose
  List<CreditCard> getCardsByUsagePurpose(UsagePurpose purpose) {
    return _cards
        .where((card) => card.usagePurposes.contains(purpose))
        .toList();
  }

  // Get paid vs free cards
  List<CreditCard> get paidCards {
    return _cards.where((card) => card.isPaidCard).toList();
  }

  List<CreditCard> get freeCards {
    return _cards.where((card) => !card.isPaidCard).toList();
  }

  // Get cards by bank
  List<CreditCard> getCardsByBank(String bankName) {
    return _cards
        .where((card) => card.bankName.toLowerCase() == bankName.toLowerCase())
        .toList();
  }

  // Get total credit limit
  double get totalCreditLimit {
    return _cards
        .where((card) => card.creditLimit != null)
        .fold(0.0, (sum, card) => sum + card.creditLimit!);
  }

  // Get total annual charges
  double get totalAnnualCharges {
    return _cards
        .where((card) => card.annualCharge != null && card.isPaidCard)
        .fold(0.0, (sum, card) => sum + card.annualCharge!);
  }

  // Get unique banks
  List<String> get uniqueBanks {
    return _cards
        .map((card) => card.bankName)
        .toSet()
        .toList()
        ..sort();
  }

  // Validate if setting card as default is allowed
  void setDefaultCardSafely(String cardId) {
    final card = getCardById(cardId);
    if (card != null) {
      // Remove default from all other cards
      for (int i = 0; i < _cards.length; i++) {
        _cards[i] = _cards[i].copyWith(
          isDefault: _cards[i].id == cardId,
        );
      }
      notifyListeners();
    }
  }

  // Bulk update cards
  void updateCards(List<CreditCard> updatedCards) {
    _cards.clear();
    _cards.addAll(updatedCards);
    notifyListeners();
  }

  // Get cards expiring soon (within next 3 months)
  List<CreditCard> get cardsExpiringSoon {
    final now = DateTime.now();
    final threeMonthsFromNow = DateTime(now.year, now.month + 3, now.day);

    return _cards.where((card) {
      final parts = card.expiryDate.split('/');
      if (parts.length != 2) return false;

      final month = int.tryParse(parts[0]);
      final year = int.tryParse(parts[1]);
      if (month == null || year == null) return false;

      final expiryDate = DateTime(2000 + year, month + 1, 0);
      return expiryDate.isBefore(threeMonthsFromNow) && expiryDate.isAfter(now);
    }).toList();
  }

  // Statistics
  Map<String, dynamic> get cardStatistics {
    return {
      'totalCards': _cards.length,
      'paidCards': paidCards.length,
      'freeCards': freeCards.length,
      'totalCreditLimit': totalCreditLimit,
      'totalAnnualCharges': totalAnnualCharges,
      'uniqueBanks': uniqueBanks.length,
      'cardsExpiringSoon': cardsExpiringSoon.length,
    };
  }
}