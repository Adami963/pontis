import 'package:pontis/src/contract/domain_contract.dart';

/// Curriculum study class presenting a set of flashcards for spaced review.
class FlashcardClass extends StudyClass {
  /// The collection of flashcards included in this study class.
  final List<Flashcard> cards;

  /// Creates a [FlashcardClass].
  const FlashcardClass({
    required super.title,
    required super.order,
    required this.cards,
  }) : super(classType: 'flashcard');

  /// Submits a recall [rating] for the given [card].
  void rateCard(Flashcard card, Rating rating) {
    throw UnimplementedError('Pending implementation.');
  }

  @override
  void start() {
    throw UnimplementedError('Pending implementation.');
  }

  @override
  bool isComplete() {
    throw UnimplementedError('Pending implementation.');
  }
}
