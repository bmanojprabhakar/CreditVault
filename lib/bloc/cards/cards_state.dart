part of 'cards_bloc.dart';

abstract class CardsState extends Equatable {
  const CardsState();

  @override
  List<Object> get props => [];
}

class CardsInitial extends CardsState {}

class CardsLoading extends CardsState {}

class CardsLoaded extends CardsState {
  final List<CreditCard> cards;
  final List<CreditCard> filteredCards;
  final String searchQuery;

  const CardsLoaded(
    this.cards, {
    this.filteredCards = const [],
    this.searchQuery = '',
  });

  @override
  List<Object> get props => [cards, filteredCards, searchQuery];

  CardsLoaded copyWith({
    List<CreditCard>? cards,
    List<CreditCard>? filteredCards,
    String? searchQuery,
  }) {
    return CardsLoaded(
      cards ?? this.cards,
      filteredCards: filteredCards ?? this.filteredCards,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  List<CreditCard> get displayCards =>
      searchQuery.isEmpty ? cards : filteredCards;
}

class CardsError extends CardsState {
  final String message;

  const CardsError(this.message);

  @override
  List<Object> get props => [message];
}

class CardOperationInProgress extends CardsState {
  final List<CreditCard> cards;
  final String operation;

  const CardOperationInProgress(this.cards, this.operation);

  @override
  List<Object> get props => [cards, operation];
}

class CardOperationSuccess extends CardsState {
  final List<CreditCard> cards;
  final String message;

  const CardOperationSuccess(this.cards, this.message);

  @override
  List<Object> get props => [cards, message];
}