import '../../models/credit_card.dart';

abstract class CardRepository {
  Future<List<CreditCard>> getAllCards();
  Future<void> addCard(CreditCard card);
  Future<void> updateCard(CreditCard card);
  Future<void> deleteCard(String cardId);
  Future<void> deleteAllCards();
  Future<CreditCard?> getCardById(String cardId);
  Future<List<CreditCard>> searchCards(String query);
}