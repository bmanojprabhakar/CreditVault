import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repositories/card_repository.dart';
import '../../models/credit_card.dart';

part 'cards_event.dart';
part 'cards_state.dart';

@injectable
class CardsBloc extends Bloc<CardsEvent, CardsState> {
  final CardRepository _cardRepository;

  CardsBloc(this._cardRepository) : super(CardsInitial()) {
    on<LoadCards>(_onLoadCards);
    on<AddCard>(_onAddCard);
    on<UpdateCard>(_onUpdateCard);
    on<DeleteCard>(_onDeleteCard);
    on<DeleteAllCards>(_onDeleteAllCards);
    on<SearchCards>(_onSearchCards);
    on<BatchUpdateCards>(_onBatchUpdateCards);
  }

  Future<void> _onLoadCards(LoadCards event, Emitter<CardsState> emit) async {
    try {
      emit(CardsLoading());
      final cards = await _cardRepository.getAllCards();
      emit(CardsLoaded(cards));
    } catch (e) {
      emit(CardsError('Failed to load cards: ${e.toString()}'));
    }
  }

  Future<void> _onAddCard(AddCard event, Emitter<CardsState> emit) async {
    final currentState = state;
    try {
      if (currentState is CardsLoaded) {
        emit(CardOperationInProgress(currentState.cards, 'Adding card...'));
      }

      await _cardRepository.addCard(event.card);
      final updatedCards = await _cardRepository.getAllCards();

      emit(CardOperationSuccess(updatedCards, 'Card added successfully'));

      // Automatically transition back to loaded state
      await Future.delayed(const Duration(milliseconds: 500));
      emit(CardsLoaded(updatedCards));
    } catch (e) {
      if (currentState is CardsLoaded) {
        emit(CardsError('Failed to add card: ${e.toString()}'));
        // Return to previous state after showing error
        await Future.delayed(const Duration(seconds: 3));
        emit(CardsLoaded(currentState.cards));
      } else {
        emit(CardsError('Failed to add card: ${e.toString()}'));
      }
    }
  }

  Future<void> _onUpdateCard(UpdateCard event, Emitter<CardsState> emit) async {
    final currentState = state;
    try {
      if (currentState is CardsLoaded) {
        emit(CardOperationInProgress(currentState.cards, 'Updating card...'));
      }

      await _cardRepository.updateCard(event.card);
      final updatedCards = await _cardRepository.getAllCards();

      emit(CardOperationSuccess(updatedCards, 'Card updated successfully'));

      // Automatically transition back to loaded state
      await Future.delayed(const Duration(milliseconds: 500));
      emit(CardsLoaded(updatedCards));
    } catch (e) {
      if (currentState is CardsLoaded) {
        emit(CardsError('Failed to update card: ${e.toString()}'));
        await Future.delayed(const Duration(seconds: 3));
        emit(CardsLoaded(currentState.cards));
      } else {
        emit(CardsError('Failed to update card: ${e.toString()}'));
      }
    }
  }

  Future<void> _onDeleteCard(DeleteCard event, Emitter<CardsState> emit) async {
    final currentState = state;
    try {
      if (currentState is CardsLoaded) {
        emit(CardOperationInProgress(currentState.cards, 'Deleting card...'));
      }

      await _cardRepository.deleteCard(event.cardId);
      final updatedCards = await _cardRepository.getAllCards();

      emit(CardOperationSuccess(updatedCards, 'Card deleted successfully'));

      // Automatically transition back to loaded state
      await Future.delayed(const Duration(milliseconds: 500));
      emit(CardsLoaded(updatedCards));
    } catch (e) {
      if (currentState is CardsLoaded) {
        emit(CardsError('Failed to delete card: ${e.toString()}'));
        await Future.delayed(const Duration(seconds: 3));
        emit(CardsLoaded(currentState.cards));
      } else {
        emit(CardsError('Failed to delete card: ${e.toString()}'));
      }
    }
  }

  Future<void> _onDeleteAllCards(DeleteAllCards event, Emitter<CardsState> emit) async {
    final currentState = state;
    try {
      if (currentState is CardsLoaded) {
        emit(CardOperationInProgress(currentState.cards, 'Deleting all cards...'));
      }

      await _cardRepository.deleteAllCards();

      emit(const CardOperationSuccess([], 'All cards deleted successfully'));

      // Automatically transition back to loaded state
      await Future.delayed(const Duration(milliseconds: 500));
      emit(const CardsLoaded([]));
    } catch (e) {
      if (currentState is CardsLoaded) {
        emit(CardsError('Failed to delete all cards: ${e.toString()}'));
        await Future.delayed(const Duration(seconds: 3));
        emit(CardsLoaded(currentState.cards));
      } else {
        emit(CardsError('Failed to delete all cards: ${e.toString()}'));
      }
    }
  }

  Future<void> _onSearchCards(SearchCards event, Emitter<CardsState> emit) async {
    final currentState = state;

    if (currentState is CardsLoaded) {
      try {
        if (event.query.isEmpty) {
          // Clear search
          emit(currentState.copyWith(
            filteredCards: [],
            searchQuery: '',
          ));
        } else {
          // Perform search
          final filteredCards = await _cardRepository.searchCards(event.query);
          emit(currentState.copyWith(
            filteredCards: filteredCards,
            searchQuery: event.query,
          ));
        }
      } catch (e) {
        // On search error, just clear the search
        emit(currentState.copyWith(
          filteredCards: [],
          searchQuery: '',
        ));
      }
    }
  }

  Future<void> _onBatchUpdateCards(BatchUpdateCards event, Emitter<CardsState> emit) async {
    final currentState = state;
    try {
      if (currentState is CardsLoaded) {
        emit(CardOperationInProgress(currentState.cards, 'Reordering cards...'));
      }

      // Update all cards in batch
      for (final card in event.cards) {
        await _cardRepository.updateCard(card);
      }

      final updatedCards = await _cardRepository.getAllCards();

      emit(CardOperationSuccess(updatedCards, 'Cards reordered successfully'));

      // Automatically transition back to loaded state
      await Future.delayed(const Duration(milliseconds: 500));
      emit(CardsLoaded(updatedCards));
    } catch (e) {
      if (currentState is CardsLoaded) {
        emit(CardsError('Failed to reorder cards: ${e.toString()}'));
        await Future.delayed(const Duration(seconds: 3));
        emit(CardsLoaded(currentState.cards));
      } else {
        emit(CardsError('Failed to reorder cards: ${e.toString()}'));
      }
    }
  }
}