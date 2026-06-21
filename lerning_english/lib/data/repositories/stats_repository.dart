import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';

class StatsData {
  final int streak;
  final int todayCount;
  final int totalLearned;
  final int masteredWords;

  const StatsData({
    required this.streak,
    required this.todayCount,
    required this.totalLearned,
    required this.masteredWords,
  });
}

class StatsRepository {
  final _dio = ApiClient().dio;

  Future<StatsData> fetchStats() async {
    final results = await Future.wait([
      _dio.get(ApiEndpoints.statsStreak),
      _dio.get(ApiEndpoints.statsToday),
      _dio.get(ApiEndpoints.statsLevelDist),
    ]);
    final streak = (results[0].data['streak'] as num?)?.toInt() ?? 0;
    final todayCount = (results[1].data['count'] as num?)?.toInt() ?? 0;
    final dist = (results[2].data['distribution'] as List?)
            ?.map((v) => (v as num).toInt())
            .toList() ??
        [];
    // dist = [level1, level2, level3, level4, level5]
    final totalLearned = dist.fold(0, (a, b) => a + b);
    final masteredWords = dist.length >= 5 ? dist[4] : 0;
    return StatsData(
      streak: streak,
      todayCount: todayCount,
      totalLearned: totalLearned,
      masteredWords: masteredWords,
    );
  }

  Future<Map<DateTime, int>> getMonthHeatmap(int year, int month) async {
    final resp = await _dio.get(ApiEndpoints.statsHeatmap(year, month));
    final data = resp.data as Map<String, dynamic>;
    return data.map((k, v) => MapEntry(DateTime.parse(k), (v as num).toInt()));
  }
}
