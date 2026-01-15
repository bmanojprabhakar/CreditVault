import 'dart:convert';
import 'package:injectable/injectable.dart';

import '../../domain/repositories/card_repository.dart';
import '../../models/credit_card.dart';
import '../../services/auth_service.dart';
import '../../services/encryption_service.dart';
import '../database/database_service.dart';

@Singleton(as: CardRepository)
class CardRepositoryImpl implements CardRepository {
  final DatabaseService _database;
  final EncryptionService _encryption;
  final AuthService _auth;

  CardRepositoryImpl(this._database, this._encryption, this._auth);

  @override
  Future<List<CreditCard>> getAllCards() async {
    final db = await _database.database;
    final masterKey = _auth.getMasterKey();

    final List<Map<String, dynamic>> maps = await db.query('cards');

    final List<CreditCard> cards = [];
    for (final map in maps) {
      try {
        final encryptedData = EncryptedData(
          data: map['encrypted_data'],
          iv: map['iv'],
          authTag: map['auth_tag'],
          salt: map['salt'],
        );

        final decryptedJson = await _encryption.decryptData(encryptedData, masterKey);
        final cardData = json.decode(decryptedJson) as Map<String, dynamic>;
        cards.add(CreditCard.fromJson(cardData));
      } catch (e) {
        // Skip corrupted cards but log the error
        // TODO: Use proper logging instead of print
        // ignore: avoid_print
        print('Error decrypting card ${map['id']}: $e');
      }
    }

    // Sort by priority (higher numbers first), then by default status, then by creation date
    cards.sort((a, b) {
      // First, sort by priority (higher numbers first)
      final priorityComparison = b.priority.compareTo(a.priority);
      if (priorityComparison != 0) return priorityComparison;

      // Then by default status (default cards first)
      final defaultComparison = b.isDefault.toString().compareTo(a.isDefault.toString());
      if (defaultComparison != 0) return defaultComparison;

      // Finally by last updated date (newest first)
      return b.lastUpdated.compareTo(a.lastUpdated);
    });

    return cards;
  }

  @override
  Future<void> addCard(CreditCard card) async {
    final db = await _database.database;
    final masterKey = _auth.getMasterKey();

    // If this card is being set as default, clear any existing default cards
    if (card.isDefault) {
      await _clearOtherDefaultCards(card.id);
    }

    final cardJson = json.encode(card.toJson());
    final encryptedData = await _encryption.encryptData(cardJson, masterKey);

    await db.insert('cards', {
      'id': card.id,
      'encrypted_data': encryptedData.data,
      'salt': encryptedData.salt,
      'iv': encryptedData.iv,
      'auth_tag': encryptedData.authTag,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> updateCard(CreditCard card) async {
    final db = await _database.database;
    final masterKey = _auth.getMasterKey();

    // If this card is being set as default, clear any existing default cards
    if (card.isDefault) {
      await _clearOtherDefaultCards(card.id);
    }

    final cardJson = json.encode(card.toJson());
    final encryptedData = await _encryption.encryptData(cardJson, masterKey);

    await db.update(
      'cards',
      {
        'encrypted_data': encryptedData.data,
        'salt': encryptedData.salt,
        'iv': encryptedData.iv,
        'auth_tag': encryptedData.authTag,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  @override
  Future<void> deleteCard(String cardId) async {
    final db = await _database.database;
    await db.delete(
      'cards',
      where: 'id = ?',
      whereArgs: [cardId],
    );
  }

  @override
  Future<void> deleteAllCards() async {
    final db = await _database.database;
    await db.delete('cards');
  }

  @override
  Future<CreditCard?> getCardById(String cardId) async {
    final db = await _database.database;
    final masterKey = _auth.getMasterKey();

    final List<Map<String, dynamic>> maps = await db.query(
      'cards',
      where: 'id = ?',
      whereArgs: [cardId],
    );

    if (maps.isEmpty) return null;

    try {
      final map = maps.first;
      final encryptedData = EncryptedData(
        data: map['encrypted_data'],
        iv: map['iv'],
        authTag: map['auth_tag'],
        salt: map['salt'],
      );

      final decryptedJson = await _encryption.decryptData(encryptedData, masterKey);
      final cardData = json.decode(decryptedJson) as Map<String, dynamic>;
      return CreditCard.fromJson(cardData);
    } catch (e) {
      // TODO: Use proper logging instead of print
      // ignore: avoid_print
      print('Error decrypting card $cardId: $e');
      return null;
    }
  }

  @override
  Future<List<CreditCard>> searchCards(String query) async {
    final allCards = await getAllCards();

    if (query.isEmpty) return allCards;

    final lowerQuery = query.toLowerCase();

    return allCards.where((card) {
      return card.cardHolderName.toLowerCase().contains(lowerQuery) ||
             card.bankName.toLowerCase().contains(lowerQuery) ||
             card.cardTypeText.toLowerCase().contains(lowerQuery) ||
             (card.customUsagePurpose?.toLowerCase().contains(lowerQuery) ?? false) ||
             card.usagePurposesText.toLowerCase().contains(lowerQuery) ||
             card.maskedCardNumber.contains(query) ||
             (card.coBrandedPartner?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  /// Clear the default flag from all other cards
  Future<void> _clearOtherDefaultCards(String exceptCardId) async {
    final allCards = await getAllCards();
    final db = await _database.database;
    final masterKey = _auth.getMasterKey();

    for (final card in allCards) {
      if (card.id != exceptCardId && card.isDefault) {
        final updatedCard = card.copyWith(isDefault: false);
        final cardJson = json.encode(updatedCard.toJson());
        final encryptedData = await _encryption.encryptData(cardJson, masterKey);

        await db.update(
          'cards',
          {
            'encrypted_data': encryptedData.data,
            'salt': encryptedData.salt,
            'iv': encryptedData.iv,
            'auth_tag': encryptedData.authTag,
            'updated_at': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [card.id],
        );
      }
    }
  }
}