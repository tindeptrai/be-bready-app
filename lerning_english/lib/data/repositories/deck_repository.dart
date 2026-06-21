import '../models/deck.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';

class DeckRepository {
  final _dio = ApiClient().dio;

  Future<List<Deck>> getAll() async {
    final resp = await _dio.get(ApiEndpoints.decks);
    return (resp.data as List).map((j) => Deck.fromJson(j as Map<String, dynamic>)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<List<Deck>> getByCourse(String courseId) async {
    final resp = await _dio.get(ApiEndpoints.decks, queryParameters: {'courseId': courseId});
    return (resp.data as List).map((j) => Deck.fromJson(j as Map<String, dynamic>)).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<Deck> createViaApi(Deck deck) async {
    final resp = await _dio.post(ApiEndpoints.decks, data: {
      'id': deck.id != 'tmp' ? deck.id : null,
      'courseId': deck.courseId,
      'name': deck.name,
      'description': deck.description,
      'category': deck.category,
    });
    return Deck.fromJson(resp.data as Map<String, dynamic>);
  }

  Future<void> updateViaApi(Deck deck) async {
    await _dio.put('${ApiEndpoints.decks}/${deck.id}', data: {
      'name': deck.name,
      'description': deck.description,
      'category': deck.category,
    });
  }

  Future<void> deleteViaApi(String id) async {
    await _dio.delete('${ApiEndpoints.decks}/$id');
  }
}
