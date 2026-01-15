part of 'cards_bloc.dart';

abstract class CardsEvent extends Equatable {
  const CardsEvent();

  @override
  List<Object> get props => [];
}

class LoadCards extends CardsEvent {}

class AddCard extends CardsEvent {
  final CreditCard card;

  const AddCard(this.card);

  @override
  List<Object> get props => [card];
}

class UpdateCard extends CardsEvent {
  final CreditCard card;

  const UpdateCard(this.card);

  @override
  List<Object> get props => [card];
}

class DeleteCard extends CardsEvent {
  final String cardId;

  const DeleteCard(this.cardId);

  @override
  List<Object> get props => [cardId];
}

class DeleteAllCards extends CardsEvent {}

class SearchCards extends CardsEvent {
  final String query;

  const SearchCards(this.query);

  @override
  List<Object> get props => [query];
}

class BatchUpdateCards extends CardsEvent {
  final List<CreditCard> cards;

  const BatchUpdateCards(this.cards);

  @override
  List<Object> get props => [cards];
}