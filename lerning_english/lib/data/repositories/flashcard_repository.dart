import '../models/flashcard.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';

class FlashcardRepository {
  final _dio = ApiClient().dio;

  Future<List<Flashcard>> getByDeck(String deckId) async {
    final resp = await _dio.get('${ApiEndpoints.decks}/$deckId/cards');
    return (resp.data as List).map((j) => Flashcard.fromJson(j as Map<String, dynamic>)).toList();
  }

  /// Thẻ đến hạn ôn trong một deck (gọi study queue).
  /// Response: { serverDate, remainingNewBudget, cards: [...] }
  Future<List<Flashcard>> getDueCards(String deckId, {int dailyNewBudget = 20}) async {
    final resp = await _dio.get(ApiEndpoints.studyQueue, queryParameters: {
      'deckId': deckId,
      'dailyNewBudget': dailyNewBudget,
    });
    final data = resp.data as Map<String, dynamic>;
    final cards = data['cards'] as List? ?? [];
    return cards.map((j) => Flashcard.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<Flashcard> createViaApi(Flashcard card) async {
    final resp = await _dio.post(ApiEndpoints.cards, data: {
      'id': card.id != 'tmp' ? card.id : null,
      'deckId': card.deckId,
      'front': card.front,
      'back': card.back,
      'example': card.example,
    });
    return Flashcard.fromJson(resp.data as Map<String, dynamic>);
  }

  Future<void> updateViaApi(Flashcard card) async {
    await _dio.put('${ApiEndpoints.cards}/${card.id}', data: {
      'front': card.front,
      'back': card.back,
      'example': card.example,
    });
  }

  Future<void> deleteViaApi(String id) async {
    await _dio.delete('${ApiEndpoints.cards}/$id');
  }

  DeckProgress getProgress(List<Flashcard> cards) {
    final learned = cards.where((c) => c.level >= 1).length;
    final mastered = cards.where((c) => c.level >= 5).length;
    return DeckProgress(total: cards.length, learned: learned, mastered: mastered);
  }
}

class DeckProgress {
  final int total;
  final int learned;
  final int mastered;

  const DeckProgress({required this.total, required this.learned, required this.mastered});

  double get ratio => total == 0 ? 0 : learned / total;
  double get masteredRatio => total == 0 ? 0 : mastered / total;
}
